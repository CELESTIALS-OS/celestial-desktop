#pragma once

#include <QObject>
#include <QString>
#include <QVariantMap>
#include <QProcess>
#include <QUrl>
#include <QVariantList>

class PackageInstaller : public QObject
{
    Q_OBJECT

    Q_PROPERTY(bool busy READ busy NOTIFY busyChanged)
    Q_PROPERTY(QString output READ output NOTIFY outputChanged)
    Q_PROPERTY(QVariantList installedApplications READ installedApplications NOTIFY applicationsChanged)
    Q_PROPERTY(QVariantList searchResults READ searchResults NOTIFY searchResultsChanged)

public:
    explicit PackageInstaller(QObject *parent = nullptr);

    bool busy() const;
    QString output() const;

    Q_INVOKABLE QVariantMap inspectPackage(const QUrl &fileUrl) const;
    Q_INVOKABLE bool installPackage(const QUrl &fileUrl);
    Q_INVOKABLE void refreshInstalledApplications();
    Q_INVOKABLE void searchApplications(const QString &query);
    Q_INVOKABLE bool removePackage(const QString &packageName);
    Q_INVOKABLE bool openInRayeStore(const QUrl &fileUrl);

signals:
    void busyChanged();
    void outputChanged();
    void applicationsChanged();
    void searchResultsChanged();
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
    QVariantList m_installedApplications;
    QVariantList m_searchResults;

public:
    QVariantList installedApplications() const;
    QVariantList searchResults() const;
};
