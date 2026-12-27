#include "PackageInstaller.h"

#include <QFileInfo>
#include <QStringList>
#include <QVariantMap>
#include <memory>

PackageInstaller::PackageInstaller(QObject *parent)
    : QObject(parent)
{
}

bool PackageInstaller::busy() const
{
    return m_busy;
}

QString PackageInstaller::output() const
{
    return m_output;
}

QVariantList PackageInstaller::installedApplications() const
{
    return m_installedApplications;
}

QVariantList PackageInstaller::searchResults() const
{
    return m_searchResults;
}

bool PackageInstaller::validatePackage(
    const QUrl &fileUrl,
    QString *canonicalPath,
    QString *error
) const
{
    if (!fileUrl.isValid() || !fileUrl.isLocalFile()) {
        *error = "Please select a local .deb package.";
        return false;
    }

    const QString filePath = fileUrl.toLocalFile();
    QFileInfo info(filePath);

    if (!info.exists() || !info.isFile() || !info.isReadable()) {
        *error = "Package file does not exist or cannot be read.";
        return false;
    }

    if (info.suffix().compare("deb", Qt::CaseInsensitive) != 0) {
        *error = "Only Debian .deb packages are supported.";
        return false;
    }

    const QString resolvedPath = info.canonicalFilePath();

    if (resolvedPath.isEmpty()) {
        *error = "Could not resolve package file path.";
        return false;
    }

    *canonicalPath = resolvedPath;
    return true;
}

QVariantMap PackageInstaller::inspectPackage(
    const QUrl &fileUrl
) const
{
    QVariantMap result;

    QString canonicalPath;
    QString error;

    if (!validatePackage(fileUrl, &canonicalPath, &error)) {
        result["success"] = false;
        result["error"] = error;
        return result;
    }

    QProcess process;

    process.setProgram("/usr/bin/dpkg-deb");
    process.setArguments({
        "-f",
        canonicalPath,
        "Package",
        "Version",
        "Architecture"
    });

    process.start();

    if (!process.waitForStarted(3000) ||
        !process.waitForFinished(10000)) {
        process.kill();
        process.waitForFinished();

        result["success"] = false;
        result["error"] = "Package inspection failed or timed out.";
        return result;
    }

    if (process.exitStatus() != QProcess::NormalExit ||
        process.exitCode() != 0) {
        result["success"] = false;
        result["error"] = QString::fromLocal8Bit(
            process.readAllStandardError()
        ).trimmed();
        return result;
    }

    const QStringList lines = QString::fromLocal8Bit(
        process.readAllStandardOutput()
    ).trimmed().split('\n');

    for (const QString &line : lines) {
        const qsizetype separator = line.indexOf(':');

        if (separator < 0)
            continue;

        const QString key = line.left(separator).trimmed().toLower();
        const QString value = line.mid(separator + 1).trimmed();

        result[key] = value;
    }

    if (!result.contains("package") ||
        !result.contains("version") ||
        !result.contains("architecture")) {
        result["success"] = false;
        result["error"] = "Package metadata is incomplete.";
        return result;
    }

    result["success"] = true;
    result["path"] = canonicalPath;

    return result;
}

void PackageInstaller::appendOutput(const QString &text)
{
    if (text.isEmpty())
        return;

    m_output += text;

    if (m_output.size() > 50000)
        m_output = m_output.right(40000);

    emit outputChanged();
}

bool PackageInstaller::finishOperation(
    QProcess *process,
    int exitCode,
    QProcess::ExitStatus exitStatus,
    const QString &successMessage,
    const QString &failureMessage,
    bool refreshApplications
)
{
    if (!process)
        return false;

    if (m_process != process)
        return false;

    appendOutput(
        QString::fromLocal8Bit(
            process->readAllStandardOutput()
        )
    );
    appendOutput(
        QString::fromLocal8Bit(
            process->readAllStandardError()
        )
    );

    const bool success =
        exitStatus == QProcess::NormalExit
        && exitCode == 0;
    const QString message =
        success ? successMessage : failureMessage;

    m_process = nullptr;
    process->deleteLater();

    m_busy = false;
    appendOutput("\n" + message + "\n");

    emit busyChanged();
    emit installationFinished(success, message);

    if (refreshApplications)
        refreshInstalledApplications();
    return true;
}

void PackageInstaller::refreshInstalledApplications()
{
    ++m_refreshGeneration;
    const quint64 generation = m_refreshGeneration;

    QProcess *process = new QProcess(this);
    m_refreshProcess = process;

    process->setProgram("/usr/bin/dpkg-query");
    process->setArguments({
        "-W",
        "-f=${binary:Package}\\t${binary:Summary}\\t${Version}\\n"
    });

    struct RefreshState {
        QByteArray stdoutBuffer;
        QByteArray stderrBuffer;
        bool completed = false;
    };
    auto state = std::make_shared<RefreshState>();
    QPointer<QProcess> processPointer(process);

    connect(
        process,
        &QProcess::readyReadStandardOutput,
        this,
        [processPointer, state]() {
            if (!processPointer)
                return;
            state->stdoutBuffer.append(
                processPointer->readAllStandardOutput()
            );
        }
    );

    connect(
        process,
        &QProcess::readyReadStandardError,
        this,
        [processPointer, state]() {
            if (!processPointer)
                return;
            state->stderrBuffer.append(
                processPointer->readAllStandardError()
            );
        }
    );

    connect(
        process,
        qOverload<int, QProcess::ExitStatus>(
            &QProcess::finished
        ),
        this,
        [this, process, processPointer, generation, state]
        (int exitCode, QProcess::ExitStatus exitStatus) {
            if (!processPointer) {
                return;
            }

            if (state->completed) {
                return;
            }

            if (m_refreshGeneration != generation
                || m_refreshProcess != process) {
                state->completed = true;
                process->deleteLater();
                return;
            }

            state->completed = true;
            state->stdoutBuffer.append(
                processPointer->readAllStandardOutput()
            );
            state->stderrBuffer.append(
                processPointer->readAllStandardError()
            );

            const bool success =
                exitStatus == QProcess::NormalExit
                && exitCode == 0;

            if (success) {
                QVariantList nextApplications;
                const QString output =
                    QString::fromLocal8Bit(
                        state->stdoutBuffer
                    );
                const QStringList lines =
                    output.split('\n', Qt::KeepEmptyParts);

                for (const QString &line : lines) {
                    if (line.isEmpty())
                        continue;

                    const QStringList fields =
                        line.split('\t');
                    if (fields.size() < 3)
                        continue;

                    QVariantMap application;
                    application["name"] = fields.value(0);
                    application["summary"] =
                        fields.value(1).isEmpty()
                            ? "Installed package"
                            : fields.value(1);
                    application["version"] = fields.value(2);
                    application["installed"] = true;
                    nextApplications.append(application);
                }

                m_installedApplications = nextApplications;
                emit applicationsChanged();
                emit applicationRefreshFinished(
                    true,
                    "Installed applications refreshed."
                );
            } else {
                const QString error =
                    QString::fromLocal8Bit(
                        state->stderrBuffer
                    ).trimmed();
                emit applicationRefreshFinished(
                    false,
                    error.isEmpty()
                        ? "Could not read installed applications."
                        : error
                );
            }

            if (m_refreshProcess == process)
                m_refreshProcess = nullptr;
            process->deleteLater();
        }
    );

    connect(
        process,
        &QProcess::errorOccurred,
        this,
        [this, process, processPointer, generation, state]
        (QProcess::ProcessError error) {
            if (!processPointer) {
                return;
            }

            if (state->completed) {
                return;
            }

            if (m_refreshGeneration != generation
                || m_refreshProcess != process) {
                state->completed = true;
                process->deleteLater();
                return;
            }

            if (error != QProcess::FailedToStart)
                return;

            state->completed = true;
            emit applicationRefreshFinished(
                false,
                "Could not start installed-application query: "
                    + processPointer->errorString()
            );

            if (m_refreshProcess == process)
                m_refreshProcess = nullptr;
            process->deleteLater();
        }
    );
    process->start();
}

void PackageInstaller::searchApplications(const QString &query)
{
    m_searchResults.clear();

    if (query.trimmed().isEmpty()) {
        emit searchResultsChanged();
        return;
    }

    QProcess process;
    process.setProgram("/usr/bin/apt-cache");
    process.setArguments({
        "search",
        query.trimmed()
    });
    process.start();

    if (!process.waitForStarted(3000)
        || !process.waitForFinished(10000))
        return;

    const QString output =
        QString::fromLocal8Bit(process.readAllStandardOutput());
    int count = 0;

    for (const QString &line : output.split('\n', Qt::SkipEmptyParts)) {
        if (count >= 100)
            break;

        const qsizetype separator = line.indexOf(" - ");

        if (separator < 0)
            continue;

        QVariantMap application;
        application["name"] =
            line.left(separator).trimmed();
        application["summary"] =
            line.mid(separator + 3).trimmed();
        application["installed"] = false;
        m_searchResults.append(application);
        ++count;
    }

    emit searchResultsChanged();
}

bool PackageInstaller::openInRayeStore(const QUrl &fileUrl)
{
    QString canonicalPath;
    QString error;

    if (!validatePackage(fileUrl, &canonicalPath, &error)) {
        appendOutput(error + "\n");
        emit installationFinished(false, error);
        return false;
    }

    const bool launched = QProcess::startDetached(
        "/usr/bin/raye-store",
        { "--install-file", canonicalPath }
    );

    if (!launched) {
        appendOutput("Could not launch Raye Store.\n");
        emit installationFinished(
            false,
            "Could not launch Raye Store."
        );
        return false;
    }

    appendOutput(
        "Opened package in Raye Store for inspection and authorization.\n"
    );
    emit installationFinished(
        true,
        "Raye Store is handling package installation."
    );
    return true;
}

bool PackageInstaller::removePackage(const QString &packageName)
{
    if (m_busy || packageName.isEmpty())
        return false;

    QProcess *process = new QProcess(this);
    QPointer<QProcess> processPointer(process);
    m_process = process;
    process->setProgram("/usr/bin/pkexec");
    process->setArguments({
        "/usr/bin/apt",
        "remove",
        "-y",
        packageName
    });

    connect(
        process,
        &QProcess::readyReadStandardOutput,
        this,
        [this, processPointer]() {
            if (!processPointer)
                return;
            appendOutput(QString::fromLocal8Bit(
                processPointer->readAllStandardOutput()
            ));
        }
    );

    connect(
        process,
        &QProcess::readyReadStandardError,
        this,
        [this, processPointer]() {
            if (!processPointer)
                return;
            appendOutput(QString::fromLocal8Bit(
                processPointer->readAllStandardError()
            ));
        }
    );

    connect(
        process,
        qOverload<int, QProcess::ExitStatus>(
            &QProcess::finished
        ),
        this,
        [this, processPointer](int exitCode, QProcess::ExitStatus exitStatus) {
            if (!processPointer)
                return;
            finishOperation(
                processPointer,
                exitCode,
                exitStatus,
                "Package removal completed.",
                "Package removal failed or was cancelled.",
                true
            );
        }
    );

    connect(
        process,
        &QProcess::errorOccurred,
        this,
        [this, processPointer](QProcess::ProcessError error) {
            if (!processPointer)
                return;

            if (error != QProcess::FailedToStart)
                return;

            finishOperation(
                processPointer,
                -1,
                QProcess::CrashExit,
                "Package removal completed.",
                "Could not start removal: "
                    + processPointer->errorString(),
                true
            );
        }
    );

    m_output.clear();
    emit outputChanged();
    m_busy = true;
    emit busyChanged();
    appendOutput("Requesting administrator authorization...\n");
    process->start();
    return true;
}

bool PackageInstaller::installPackage(const QUrl &fileUrl)
{
    if (m_busy)
        return false;

    const QVariantMap package = inspectPackage(fileUrl);

    if (!package.value("success").toBool()) {
        appendOutput(package.value("error").toString() + "\n");
        return false;
    }

    const QString canonicalPath = package.value("path").toString();

    QProcess *process = new QProcess(this);
    QPointer<QProcess> processPointer(process);
    m_process = process;

    process->setProgram("/usr/bin/pkexec");
    process->setArguments({
        "/usr/bin/apt",
        "install",
        "-y",
        canonicalPath
    });

    connect(
        process,
        &QProcess::readyReadStandardOutput,
        this,
        [this, processPointer]() {
            if (!processPointer)
                return;
            appendOutput(QString::fromLocal8Bit(
                processPointer->readAllStandardOutput()
            ));
        }
    );

    connect(
        process,
        &QProcess::readyReadStandardError,
        this,
        [this, processPointer]() {
            if (!processPointer)
                return;
            appendOutput(QString::fromLocal8Bit(
                processPointer->readAllStandardError()
            ));
        }
    );

    connect(
        process,
        qOverload<int, QProcess::ExitStatus>(
            &QProcess::finished
        ),
        this,
        [this, processPointer](int exitCode, QProcess::ExitStatus exitStatus) {
            if (!processPointer)
                return;
            finishOperation(
                processPointer,
                exitCode,
                exitStatus,
                "Package installation completed.",
                "Package installation failed or was cancelled.",
                false
            );
        }
    );

    connect(
        process,
        &QProcess::errorOccurred,
        this,
        [this, processPointer](QProcess::ProcessError error) {
            if (!processPointer)
                return;

            if (error != QProcess::FailedToStart)
                return;

            finishOperation(
                processPointer,
                -1,
                QProcess::CrashExit,
                "Package installation completed.",
                "Could not start installer: "
                    + processPointer->errorString(),
                false
            );
        }
    );

    m_output.clear();
    emit outputChanged();

    m_busy = true;
    emit busyChanged();

    appendOutput("Requesting administrator authorization...\n");

    process->start();

    return true;
}
