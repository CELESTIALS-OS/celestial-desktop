#pragma once

#include <QObject>
#include <QString>
#include <QVariantList>
#include <QProcess>

class SystemUpdateManager : public QObject
{
    Q_OBJECT

    Q_PROPERTY(bool busy READ busy NOTIFY busyChanged)
    Q_PROPERTY(bool checking READ checking NOTIFY busyChanged)
    Q_PROPERTY(QString status READ status NOTIFY statusChanged)
    Q_PROPERTY(QVariantList updates READ updates NOTIFY updatesChanged)
    Q_PROPERTY(QString lastChecked READ lastChecked NOTIFY lastCheckedChanged)

public:
    explicit SystemUpdateManager(QObject *parent = nullptr);

    bool busy() const;
    bool checking() const;
    QString status() const;
    QVariantList updates() const;
    QString lastChecked() const;

    Q_INVOKABLE void refreshAvailable();
    Q_INVOKABLE void checkForUpdates();
    Q_INVOKABLE void downloadUpdates();
    Q_INVOKABLE void installUpdates();

signals:
    void busyChanged();
    void statusChanged();
    void updatesChanged();
    void lastCheckedChanged();
    void operationFinished(bool success, const QString &message);

private:
    void setBusy(bool busy);
    void startProcess(const QString &program,
                      const QStringList &arguments,
                      const QString &successStatus);
    void parseAvailable(const QString &output);

    bool m_busy = false;
    bool m_checking = false;
    QString m_status = "Update status is ready.";
    QString m_lastChecked = "Never";
    QVariantList m_updates;
    QProcess *m_process = nullptr;
};
