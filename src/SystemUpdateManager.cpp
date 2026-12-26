#include "SystemUpdateManager.h"

#include <QDateTime>
#include <QVariantMap>
#include <QStringList>

SystemUpdateManager::SystemUpdateManager(QObject *parent)
    : QObject(parent)
{
    refreshAvailable();
}

bool SystemUpdateManager::busy() const
{
    return m_busy;
}

bool SystemUpdateManager::checking() const
{
    return m_checking;
}

QString SystemUpdateManager::status() const
{
    return m_status;
}

QVariantList SystemUpdateManager::updates() const
{
    return m_updates;
}

QString SystemUpdateManager::lastChecked() const
{
    return m_lastChecked;
}

void SystemUpdateManager::setBusy(bool busy)
{
    if (m_busy == busy)
        return;

    m_busy = busy;
    emit busyChanged();
}

void SystemUpdateManager::parseAvailable(const QString &output)
{
    QVariantList next;

    for (const QString &line : output.split('\n', Qt::SkipEmptyParts)) {
        if (!line.contains("]"))
            continue;

        const QStringList fields =
            line.split(' ', Qt::SkipEmptyParts);

        if (fields.size() < 2)
            continue;

        QString name = fields.at(0);
        if (name.endsWith('/'))
            name.chop(1);

        QVariantMap update;
        update["name"] = name;
        update["detail"] = fields.mid(1).join(' ');
        next.append(update);
    }

    m_updates = next;
    emit updatesChanged();
}

void SystemUpdateManager::refreshAvailable()
{
    if (m_busy)
        return;

    setBusy(true);
    m_checking = false;
    m_status = "Reading available package updates...";
    emit statusChanged();

    m_process = new QProcess(this);
    m_process->setProgram("/usr/bin/apt");
    m_process->setArguments({ "list", "--upgradable" });

    connect(
        m_process,
        &QProcess::readyReadStandardOutput,
        this,
        [this]() {
            parseAvailable(
                QString::fromLocal8Bit(
                    m_process->readAllStandardOutput()
                )
            );
        }
    );

    connect(
        m_process,
        qOverload<int, QProcess::ExitStatus>(
            &QProcess::finished
        ),
        this,
        [this](int exitCode, QProcess::ExitStatus exitStatus) {
            QProcess *finishedProcess = m_process;
            setBusy(false);
            m_checking = false;

            if (exitStatus == QProcess::NormalExit && exitCode == 0) {
                m_status = m_updates.isEmpty()
                    ? "Your system is up to date."
                    : QString::number(m_updates.size())
                      + " package update(s) available.";
            } else {
                m_status = "Could not read the package update cache.";
            }

            m_lastChecked =
                QDateTime::currentDateTime().toString(
                    "MMM d, yyyy  h:mm AP"
                );
            emit lastCheckedChanged();
            emit statusChanged();
            emit busyChanged();
            emit operationFinished(
                exitStatus == QProcess::NormalExit && exitCode == 0,
                m_status
            );
            m_process->deleteLater();
            m_process = nullptr;
        }
    );

    m_process->start();
}

void SystemUpdateManager::checkForUpdates()
{
    if (m_busy)
        return;

    setBusy(true);
    m_checking = true;
    m_status =
        "Authorization is required to refresh package information.";
    emit statusChanged();

    m_process = new QProcess(this);
    m_process->setProgram("/usr/bin/pkexec");
    m_process->setArguments({
        "/usr/bin/apt",
        "update"
    });

    connect(
        m_process,
        &QProcess::readyReadStandardOutput,
        this,
        [this]() {
            const QString text =
                QString::fromLocal8Bit(
                    m_process->readAllStandardOutput()
                ).trimmed();

            if (!text.isEmpty()) {
                m_status = text.right(400);
                emit statusChanged();
            }
        }
    );

    connect(
        m_process,
        &QProcess::readyReadStandardError,
        this,
        [this]() {
            const QString text =
                QString::fromLocal8Bit(
                    m_process->readAllStandardError()
                ).trimmed();

            if (!text.isEmpty()) {
                m_status = text.right(400);
                emit statusChanged();
            }
        }
    );

    connect(
        m_process,
        qOverload<int, QProcess::ExitStatus>(
            &QProcess::finished
        ),
        this,
        [this](int exitCode, QProcess::ExitStatus exitStatus) {
            QProcess *finishedProcess = m_process;
            setBusy(false);
            m_checking = false;

            if (exitStatus == QProcess::NormalExit && exitCode == 0) {
                m_status =
                    "Package information refreshed successfully.";
                refreshAvailable();
            } else {
                m_status =
                    "Update check was cancelled or failed.";
                emit statusChanged();
                emit busyChanged();
                emit operationFinished(false, m_status);
            }

            finishedProcess->deleteLater();
            if (m_process == finishedProcess)
                m_process = nullptr;
        }
    );

    m_process->start();
}

void SystemUpdateManager::downloadUpdates()
{
    if (m_busy)
        return;

    setBusy(true);
    m_status =
        "Authorization is required to download system updates.";
    emit statusChanged();

    m_process = new QProcess(this);
    m_process->setProgram("/usr/bin/pkexec");
    m_process->setArguments({
        "/usr/bin/apt",
        "dist-upgrade",
        "--download-only",
        "-y"
    });

    connect(
        m_process,
        &QProcess::readyReadStandardOutput,
        this,
        [this]() {
            m_status = QString::fromLocal8Bit(
                m_process->readAllStandardOutput()
            ).trimmed().right(400);
            emit statusChanged();
        }
    );

    connect(
        m_process,
        qOverload<int, QProcess::ExitStatus>(
            &QProcess::finished
        ),
        this,
        [this](int exitCode, QProcess::ExitStatus exitStatus) {
            QProcess *finishedProcess = m_process;
            const bool success =
                exitStatus == QProcess::NormalExit && exitCode == 0;
            m_status = success
                ? "Updates downloaded successfully."
                : "Update download was cancelled or failed.";
            setBusy(false);
            emit statusChanged();
            emit busyChanged();
            emit operationFinished(success, m_status);
            finishedProcess->deleteLater();
            if (m_process == finishedProcess)
                m_process = nullptr;
        }
    );

    m_process->start();
}

void SystemUpdateManager::installUpdates()
{
    if (m_busy)
        return;

    setBusy(true);
    m_status =
        "Authorization is required to install system updates.";
    emit statusChanged();

    m_process = new QProcess(this);
    m_process->setProgram("/usr/bin/pkexec");
    m_process->setArguments({
        "/usr/bin/apt",
        "dist-upgrade",
        "-y"
    });

    connect(
        m_process,
        &QProcess::readyReadStandardOutput,
        this,
        [this]() {
            m_status = QString::fromLocal8Bit(
                m_process->readAllStandardOutput()
            ).trimmed().right(400);
            emit statusChanged();
        }
    );

    connect(
        m_process,
        qOverload<int, QProcess::ExitStatus>(
            &QProcess::finished
        ),
        this,
        [this](int exitCode, QProcess::ExitStatus exitStatus) {
            QProcess *finishedProcess = m_process;
            const bool success =
                exitStatus == QProcess::NormalExit && exitCode == 0;
            m_status = success
                ? "Updates installed successfully. A reboot may be required."
                : "Update installation was cancelled or failed.";
            setBusy(false);
            emit statusChanged();
            emit busyChanged();
            emit operationFinished(success, m_status);
            refreshAvailable();
            finishedProcess->deleteLater();
            if (m_process == finishedProcess)
                m_process = nullptr;
        }
    );

    m_process->start();
}
