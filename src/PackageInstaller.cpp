#include "PackageInstaller.h"

#include <QFileInfo>
#include <QStringList>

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
