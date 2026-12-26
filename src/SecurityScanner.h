#pragma once

#include <QObject>
#include <QString>
#include <QProcess>

class SecurityScanner : public QObject
{
    Q_OBJECT

    Q_PROPERTY(bool available READ available NOTIFY availabilityChanged)
    Q_PROPERTY(bool busy READ busy NOTIFY busyChanged)
    Q_PROPERTY(QString status READ status NOTIFY statusChanged)
    Q_PROPERTY(QString result READ result NOTIFY resultChanged)

public:
    explicit SecurityScanner(QObject *parent = nullptr);

    bool available() const;
    bool busy() const;
    QString status() const;
    QString result() const;

    Q_INVOKABLE void scanPath(const QString &path);

signals:
    void availabilityChanged();
    void busyChanged();
    void statusChanged();
    void resultChanged();

private:
    bool m_available = false;
    bool m_busy = false;
    QString m_status;
    QString m_result = "No scan has been performed.";
    QProcess *m_process = nullptr;
};
