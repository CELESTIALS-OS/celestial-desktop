#include "SecurityScanner.h"

#include <QDir>
#include <QFileInfo>

SecurityScanner::SecurityScanner(QObject *parent)
    : QObject(parent)
{
    m_available =
        QFileInfo("/usr/bin/clamscan").isExecutable();

    m_status = m_available
        ? "ClamAV is available for on-demand scanning."
        : "ClamAV is not installed. No scan engine is available.";
}

bool SecurityScanner::available() const
{
    return m_available;
}

bool SecurityScanner::busy() const
{
    return m_busy;
}

QString SecurityScanner::status() const
{
    return m_status;
}

QString SecurityScanner::result() const
{
    return m_result;
}

void SecurityScanner::scanPath(const QString &path)
{
    if (m_busy)
        return;

    if (!m_available) {
        m_status = "Cannot scan: ClamAV is not installed.";
        m_result = "Failed — scan engine unavailable";
        emit statusChanged();
        emit resultChanged();
        return;
    }

    QFileInfo info(path);

    if (!info.exists()) {
        m_status = "Cannot scan: the selected path does not exist.";
        m_result = "Failed — invalid path";
        emit statusChanged();
        emit resultChanged();
        return;
    }

    m_busy = true;
    m_status = "Scanning " + info.absoluteFilePath();
    m_result = "Scan in progress";
    emit busyChanged();
    emit statusChanged();
    emit resultChanged();

    m_process = new QProcess(this);
    m_process->setProgram("/usr/bin/clamscan");
    m_process->setArguments({
        "--infected",
        "--recursive",
        "--no-summary",
        info.absoluteFilePath()
    });

    connect(
        m_process,
        qOverload<int, QProcess::ExitStatus>(
            &QProcess::finished
        ),
        this,
        [this](int exitCode, QProcess::ExitStatus exitStatus) {
            const QString output =
                QString::fromLocal8Bit(
                    m_process->readAllStandardOutput()
                ).trimmed();

            if (exitStatus != QProcess::NormalExit) {
                m_result = "Failed — scanner process terminated";
            } else if (exitCode == 0) {
                m_result = "Clean — no threats reported";
            } else if (exitCode == 1) {
                m_result = "Suspicious — detection reported";
            } else {
                m_result = "Failed — scan engine error";
            }

            m_status = output.isEmpty()
                ? m_result
                : output.right(600);
            m_busy = false;

            emit busyChanged();
            emit statusChanged();
            emit resultChanged();

            m_process->deleteLater();
            m_process = nullptr;
        }
    );

    m_process->start();
}
