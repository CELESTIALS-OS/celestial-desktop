#include "BrowserManager.h"

#include <QDir>
#include <QFile>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QStandardPaths>
#include <QVariantMap>
#include <QDateTime>
#include <QtWebEngineQuick/QQuickWebEngineProfile>
#include <QtWebEngineQuick/QQuickWebEngineDownloadRequest>

BrowserManager::BrowserManager(QObject *parent)
    : QObject(parent)
{
    load();
}

BrowserManager::BrowserManager(
    QObject *parent,
    QQuickWebEngineProfile *profile
) : QObject(parent)
{
    load();

    if (!profile)
        return;

    connect(
        profile,
        &QQuickWebEngineProfile::downloadRequested,
        this,
        [this](QQuickWebEngineDownloadRequest *download) {
            if (!download)
                return;

            download->setDownloadDirectory(
                QStandardPaths::writableLocation(
                    QStandardPaths::DownloadLocation
                )
            );
            download->setDownloadFileName(
                download->suggestedFileName()
            );
            download->accept();

            QVariantMap item;
            item["name"] = download->downloadFileName();
            item["state"] = "Started";
            item["url"] = download->url().toString();
            m_downloads.prepend(item);
            emit downloadsChanged();
        }
    );

    connect(
        profile,
        &QQuickWebEngineProfile::downloadFinished,
        this,
        [this](QQuickWebEngineDownloadRequest *download) {
            if (!download)
                return;

            for (int i = 0; i < m_downloads.size(); ++i) {
                QVariantMap item =
                    m_downloads.at(i).toMap();

                if (item.value("url").toString()
                    == download->url().toString()) {
                    item["state"] = download->isFinished()
                        ? "Completed"
                        : "Interrupted";
                    m_downloads[i] = item;
                    emit downloadsChanged();
                    break;
                }
            }
        }
    );
}

QVariantList BrowserManager::bookmarks() const
{
    return m_bookmarks;
}

QVariantList BrowserManager::history() const
{
    return m_history;
}

QVariantList BrowserManager::downloads() const
{
    return m_downloads;
}

QString BrowserManager::bookmarksPath() const
{
    const QString config =
        QStandardPaths::writableLocation(
            QStandardPaths::AppConfigLocation
        );
    QDir().mkpath(config);
    return config + "/bookmarks.json";
}

QString BrowserManager::historyPath() const
{
    const QString config =
        QStandardPaths::writableLocation(
            QStandardPaths::AppConfigLocation
        );
    QDir().mkpath(config);
    return config + "/history.json";
}

void BrowserManager::load()
{
    for (const QString &path : { bookmarksPath(), historyPath() }) {
        QFile file(path);

        if (!file.open(QIODevice::ReadOnly))
            continue;

        const QJsonDocument document =
            QJsonDocument::fromJson(file.readAll());

        if (!document.isArray())
            continue;

        QVariantList entries;
        const QJsonArray array = document.array();

        for (const QJsonValue &value : array)
            entries.append(value.toObject().toVariantMap());

        if (path == bookmarksPath())
            m_bookmarks = entries;
        else
            m_history = entries;
    }

    emit bookmarksChanged();
    emit historyChanged();
}

void BrowserManager::saveBookmarks()
{
    QJsonArray array;

    for (const QVariant &entry : m_bookmarks)
        array.append(QJsonObject::fromVariantMap(entry.toMap()));

    QFile file(bookmarksPath());

    if (file.open(QIODevice::WriteOnly | QIODevice::Truncate))
        file.write(QJsonDocument(array).toJson());
}

void BrowserManager::saveHistory()
{
    QJsonArray array;

    for (const QVariant &entry : m_history)
        array.append(QJsonObject::fromVariantMap(entry.toMap()));

    QFile file(historyPath());

    if (file.open(QIODevice::WriteOnly | QIODevice::Truncate))
        file.write(QJsonDocument(array).toJson());
}

void BrowserManager::addBookmark(const QString &title, const QString &url)
{
    if (title.isEmpty() || url.isEmpty())
        return;

    for (const QVariant &entry : m_bookmarks) {
        if (entry.toMap().value("url").toString() == url)
            return;
    }

    QVariantMap bookmark;
    bookmark["title"] = title;
    bookmark["url"] = url;
    m_bookmarks.prepend(bookmark);
    saveBookmarks();
    emit bookmarksChanged();
}

void BrowserManager::removeBookmark(const QString &url)
{
    for (int i = 0; i < m_bookmarks.size(); ++i) {
        if (m_bookmarks.at(i).toMap().value("url").toString() == url) {
            m_bookmarks.removeAt(i);
            break;
        }
    }

    saveBookmarks();
    emit bookmarksChanged();
}

void BrowserManager::recordHistory(const QString &title, const QString &url)
{
    if (url.isEmpty() || url.startsWith("about:"))
        return;

    QVariantMap entry;
    entry["title"] = title.isEmpty() ? url : title;
    entry["url"] = url;
    entry["time"] =
        QDateTime::currentDateTime().toString("MMM d, h:mm AP");

    m_history.removeIf([&entry](const QVariant &existing) {
        return existing.toMap().value("url").toString()
               == entry.value("url").toString();
    });

    m_history.prepend(entry);

    if (m_history.size() > 200)
        m_history = m_history.mid(0, 200);

    saveHistory();
    emit historyChanged();
}

void BrowserManager::clearHistory()
{
    m_history.clear();
    saveHistory();
    emit historyChanged();
}

void BrowserManager::clearDownloads()
{
    m_downloads.clear();
    emit downloadsChanged();
}
