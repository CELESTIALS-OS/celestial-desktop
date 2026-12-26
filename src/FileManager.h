#pragma once

#include <QObject>
#include <QString>
#include <QVariantList>
#include <QVariantMap>

class FileManager : public QObject
{
    Q_OBJECT

    Q_PROPERTY(QString currentPath READ currentPath NOTIFY currentPathChanged)
    Q_PROPERTY(QVariantList entries READ entries NOTIFY entriesChanged)
    Q_PROPERTY(QVariantMap storage READ storage NOTIFY storageChanged)

public:
    explicit FileManager(QObject *parent = nullptr);

    QString currentPath() const;
    QVariantList entries() const;
    QVariantMap storage() const;

    Q_INVOKABLE void refresh();
    Q_INVOKABLE void navigateTo(const QString &path);
    Q_INVOKABLE void navigateHome();
    Q_INVOKABLE void navigateUp();
    Q_INVOKABLE QString location(const QString &name) const;
    Q_INVOKABLE bool openPath(const QString &path);
    Q_INVOKABLE void search(const QString &text);
    Q_INVOKABLE void copyPaths(const QVariantList &paths);
    Q_INVOKABLE void cutPaths(const QVariantList &paths);
    Q_INVOKABLE bool paste();
    Q_INVOKABLE bool renamePath(const QString &path, const QString &name);
    Q_INVOKABLE void deletePaths(const QVariantList &paths);
    Q_INVOKABLE QVariantMap properties(const QString &path) const;

signals:
    void currentPathChanged();
    void entriesChanged();
    void storageChanged();
    void errorOccurred(const QString &message);
    void operationFinished(const QString &message);
    void debianPackageSelected(const QString &path);
    void browserUrlSelected(const QString &url);

private:
    bool copyPath(const QString &source, const QString &destination);
    bool removePath(const QString &path);

    QString m_currentPath;
    QVariantList m_entries;
    QVariantMap m_storage;
    QStringList m_clipboardPaths;
    bool m_clipboardCut = false;
};
