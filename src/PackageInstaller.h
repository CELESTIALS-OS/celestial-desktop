#pragma once

#include <QObject>
#include <QString>
#include <QVariantMap>
#include <QProcess>
#include <QUrl>

class PackageInstaller : public QObject
{
    Q_OBJECT

    Q_PROPERTY(bool busy READ busy NOTIFY busyChanged)
    Q_PROPERTY(QString output READ output NOTIFY outputChanged)

public:
    explicit PackageInstaller(QObject *parent = nullptr);

    bool busy() const;
    QString output() const;

    Q_INVOKABLE QVariantMap inspectPackage(const QUrl &fileUrl) const;
    Q_INVOKABLE bool installPackage(const QUrl &fileUrl);

signals:
    void busyChanged();
    void outputChanged();
    void installationFinished(bool success, const QString &message);

private:
    bool validatePackage(
        const QUrl &fileUrl,
        QString *canonicalPath,
        QString *error
    ) const;

    void appendOutput(const QString &text);

    QProcess *m_process = nullptr;
    bool m_busy = false;
    QString m_output;
};
