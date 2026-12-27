#pragma once

#include <QObject>
#include <QString>
#include <QVariantList>

class QQuickWebEngineProfile;

class BrowserManager : public QObject
{
    Q_OBJECT

    Q_PROPERTY(QVariantList bookmarks READ bookmarks NOTIFY bookmarksChanged)
    Q_PROPERTY(QVariantList history READ history NOTIFY historyChanged)
    Q_PROPERTY(QVariantList downloads READ downloads NOTIFY downloadsChanged)

public:
    explicit BrowserManager(QObject *parent = nullptr);
    explicit BrowserManager(
        QObject *parent,
        QQuickWebEngineProfile *profile
    );

    QVariantList bookmarks() const;
    QVariantList history() const;
    QVariantList downloads() const;

    Q_INVOKABLE void addBookmark(const QString &title, const QString &url);
    Q_INVOKABLE void removeBookmark(const QString &url);
    Q_INVOKABLE void recordHistory(const QString &title, const QString &url);
    Q_INVOKABLE void clearHistory();
    Q_INVOKABLE void clearDownloads();

signals:
    void bookmarksChanged();
    void historyChanged();
    void downloadsChanged();

private:
    void load();
    void saveBookmarks();
    void saveHistory();

    QString bookmarksPath() const;
    QString historyPath() const;

    QVariantList m_bookmarks;
    QVariantList m_history;
    QVariantList m_downloads;
};
