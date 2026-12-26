#include "PackageInstaller.h"

#include <QFileInfo>
#include <QStringList>
#include <QVariantMap>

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

void PackageInstaller::refreshInstalledApplications()
{
    QProcess process;
    process.setProgram("/usr/bin/dpkg-query");
    process.setArguments({
        "-W",
        "-f=${binary:Package}\\t${binary:Summary}\\t${Version}\\n"
    });
    process.start();

    if (!process.waitForStarted(3000)
        || !process.waitForFinished(10000)) {
        emit installationFinished(
            false,
            "Could not read installed applications."
        );
        return;
    }

    m_installedApplications.clear();

    const QString output =
        QString::fromLocal8Bit(process.readAllStandardOutput());

    for (const QString &line : output.split('\n', Qt::SkipEmptyParts)) {
        const QStringList fields =
            line.split('\t');

        if (fields.isEmpty())
            continue;

        QVariantMap application;
        application["name"] = fields.value(0);
        application["summary"] =
            fields.value(1).isEmpty()
                ? "Installed package"
                : fields.value(1);
        application["version"] = fields.value(2);
        application["installed"] = true;
        m_installedApplications.append(application);
    }

    emit applicationsChanged();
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

    m_process = new QProcess(this);
    m_process->setProgram("/usr/bin/pkexec");
    m_process->setArguments({
        "/usr/bin/apt",
        "remove",
        "-y",
        packageName
    });

    connect(
        m_process,
        &QProcess::readyReadStandardOutput,
        this,
        [this]() {
            appendOutput(QString::fromLocal8Bit(
                m_process->readAllStandardOutput()
            ));
        }
    );

    connect(
        m_process,
        &QProcess::readyReadStandardError,
        this,
        [this]() {
            appendOutput(QString::fromLocal8Bit(
                m_process->readAllStandardError()
            ));
        }
    );

    connect(
        m_process,
        qOverload<int, QProcess::ExitStatus>(
            &QProcess::finished
        ),
        this,
        [this](int exitCode, QProcess::ExitStatus exitStatus) {
            const bool success =
                exitStatus == QProcess::NormalExit &&
                exitCode == 0;
            const QString message = success
                ? "Package removal completed."
                : "Package removal failed or was cancelled.";

            m_busy = false;
            emit busyChanged();
            appendOutput("\n" + message + "\n");
            emit installationFinished(success, message);
            refreshInstalledApplications();
            m_process->deleteLater();
            m_process = nullptr;
        }
    );

    m_output.clear();
    emit outputChanged();
    m_busy = true;
    emit busyChanged();
    appendOutput("Requesting administrator authorization...\n");
    m_process->start();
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

    m_process = new QProcess(this);

    m_process->setProgram("/usr/bin/pkexec");
    m_process->setArguments({
        "/usr/bin/apt",
        "install",
        "-y",
        canonicalPath
    });

    connect(
        m_process,
        &QProcess::readyReadStandardOutput,
        this,
        [this]() {
            appendOutput(QString::fromLocal8Bit(
                m_process->readAllStandardOutput()
            ));
        }
    );

    connect(
        m_process,
        &QProcess::readyReadStandardError,
        this,
        [this]() {
            appendOutput(QString::fromLocal8Bit(
                m_process->readAllStandardError()
            ));
        }
    );

    connect(
        m_process,
        qOverload<int, QProcess::ExitStatus>(
            &QProcess::finished
        ),
        this,
        [this](int exitCode, QProcess::ExitStatus exitStatus) {
            appendOutput(QString::fromLocal8Bit(
                m_process->readAllStandardOutput()
            ));

            appendOutput(QString::fromLocal8Bit(
                m_process->readAllStandardError()
            ));

            const bool success =
                exitStatus == QProcess::NormalExit &&
                exitCode == 0;

            const QString message = success
                ? "Package installation completed."
                : "Package installation failed or was cancelled.";

            m_busy = false;
            emit busyChanged();

            appendOutput("\n" + message + "\n");
            emit installationFinished(success, message);

            m_process->deleteLater();
            m_process = nullptr;
        }
    );

    connect(
        m_process,
        &QProcess::errorOccurred,
        this,
        [this](QProcess::ProcessError error) {
            if (error != QProcess::FailedToStart)
                return;

            const QString message = m_process->errorString();

            m_busy = false;
            emit busyChanged();

            appendOutput("\nCould not start installer: " + message + "\n");
            emit installationFinished(false, message);

            m_process->deleteLater();
            m_process = nullptr;
        }
    );

    m_output.clear();
    emit outputChanged();

    m_busy = true;
    emit busyChanged();

    appendOutput("Requesting administrator authorization...\n");

    m_process->start();

    return true;
}
