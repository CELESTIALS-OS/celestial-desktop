#include "NotificationManager.h"

#include <QDBusConnection>
#include <QDBusInterface>
#include <QDBusPendingCallWatcher>
#include <QDBusPendingReply>
#include <QDateTime>
#include <QDir>
#include <QFileInfo>
#include <QSettings>
#include <QSqlError>
#include <QSqlQuery>
#include <QSet>
#include <QStandardPaths>
#include <QTimer>
#include <QUuid>
#include <QVariantMap>
#include <algorithm>
#include <memory>

namespace {

constexpr int maximumHistorySize = 200;

}

NotificationManager::NotificationManager(QObject *parent)
    : NotificationManager(QString(), parent)
{
}

NotificationManager::NotificationManager(
    const QString &databasePath,
    QObject *parent
)
    : QObject(parent),
      m_connectionName(
          QStringLiteral("celestial-notifications-%1")
              .arg(QUuid::createUuid().toString(QUuid::WithoutBraces)))
{
    QSettings settings(
        QSettings::NativeFormat,
        QSettings::UserScope,
        "Celestial",
        "Notifications"
    );
    m_doNotDisturb = settings.value("doNotDisturb", false).toBool();
    openDatabase(databasePath);
}

NotificationManager::~NotificationManager()
{
    if (m_database.isValid()) {
        m_database.close();
        m_database = QSqlDatabase();
        QSqlDatabase::removeDatabase(m_connectionName);
    }
}

bool NotificationManager::openDatabase(const QString &databasePath)
{
    m_databasePath = databasePath;
    if (m_databasePath.isEmpty()) {
        const QString dataPath =
            QStandardPaths::writableLocation(
                QStandardPaths::AppDataLocation
            );
        if (dataPath.isEmpty() || !QDir().mkpath(dataPath)) {
            m_lastError = QStringLiteral(
                "Could not create the notification data directory.");
            emit errorOccurred(m_lastError);
            return false;
        }
        m_databasePath =
            dataPath + QStringLiteral("/notifications.sqlite");
    } else if (m_databasePath != QStringLiteral(":memory:")) {
        const QFileInfo databaseInfo(m_databasePath);
        if (!QDir().mkpath(databaseInfo.absolutePath())) {
            m_lastError = QStringLiteral(
                "Could not create the notification database directory.");
            emit errorOccurred(m_lastError);
            return false;
        }
    }

    m_database = QSqlDatabase::addDatabase("QSQLITE", m_connectionName);
    m_database.setDatabaseName(m_databasePath);
    if (!m_database.open()) {
        reportDatabaseError(
            QStringLiteral("Could not open the notification database"),
            m_database.lastError());
        return false;
    }
    return initializeSchema() && reloadNotifications();
}

bool NotificationManager::initializeSchema()
{
    {
        QSqlQuery create(m_database);
        if (!create.exec(
            "CREATE TABLE IF NOT EXISTS notifications ("
            "id INTEGER PRIMARY KEY AUTOINCREMENT,"
            "application TEXT NOT NULL DEFAULT '',"
            "title TEXT,"
            "message TEXT,"
            "category TEXT NOT NULL DEFAULT '',"
            "action_id TEXT,"
            "created_at TEXT NOT NULL DEFAULT '',"
            "unread INTEGER NOT NULL DEFAULT 1,"
            "dedupe_key TEXT"
            ")")) {
            reportDatabaseError(
                QStringLiteral("Could not initialize the notification history"),
                create.lastError());
            return false;
        }
    }

    QSet<QString> columns;
    QSqlQuery inspect(m_database);
    if (!inspect.exec("PRAGMA table_info(notifications)")) {
        reportDatabaseError(
            QStringLiteral("Could not inspect notification history schema"),
            inspect.lastError());
        return false;
    }
    while (inspect.next())
        columns.insert(inspect.value(1).toString());
    if (!columns.contains("id")) {
        m_lastError = QStringLiteral(
            "The existing notification history has no usable ID column.");
        emit errorOccurred(m_lastError);
        return false;
    }

    const auto addColumn = [this, &columns](
                               const QString &name,
                               const QString &definition) {
        if (columns.contains(name))
            return true;
        QSqlQuery alter(m_database);
        if (!alter.exec(
                QStringLiteral("ALTER TABLE notifications ADD COLUMN %1 %2")
                    .arg(name, definition))) {
            reportDatabaseError(
                QStringLiteral("Could not migrate notification history schema"),
                alter.lastError());
            return false;
        }
        columns.insert(name);
        return true;
    };

    const bool migrateReadState = !columns.contains("unread");
    const QList<QPair<QString, QString>> requiredColumns{
        {"application", "TEXT NOT NULL DEFAULT ''"},
        {"title", "TEXT NOT NULL DEFAULT ''"},
        {"message", "TEXT NOT NULL DEFAULT ''"},
        {"category", "TEXT NOT NULL DEFAULT ''"},
        {"action_id", "TEXT"},
        {"created_at", "TEXT NOT NULL DEFAULT ''"},
        {"unread", "INTEGER NOT NULL DEFAULT 1"},
        {"dedupe_key", "TEXT"}
    };
    for (const auto &column : requiredColumns) {
        if (!addColumn(column.first, column.second))
            return false;
    }

    QSqlQuery migrate(m_database);
    QString applicationSource;
    if (columns.contains("app_name"))
        applicationSource = "app_name";
    else if (columns.contains("application_name"))
        applicationSource = "application_name";
    if (!applicationSource.isEmpty()
        && !migrate.exec(
            QStringLiteral(
                "UPDATE notifications SET application=COALESCE("
                "NULLIF(application,''),%1,'')")
                    .arg(applicationSource))) {
        reportDatabaseError(
            QStringLiteral("Could not preserve notification application names"),
            migrate.lastError());
        return false;
    }
    if (columns.contains("timestamp")
        && !migrate.exec(
            "UPDATE notifications SET created_at=timestamp "
            "WHERE created_at='' OR created_at IS NULL")) {
        reportDatabaseError(
            QStringLiteral("Could not preserve notification timestamps"),
            migrate.lastError());
        return false;
    }
    const QString readSource = columns.contains("read")
                               ? QStringLiteral("\"read\"")
                               : columns.contains("is_read")
                                 ? QStringLiteral("is_read")
                                 : QString();
    if (migrateReadState && !readSource.isEmpty()
        && !migrate.exec(
            QStringLiteral(
                "UPDATE notifications SET unread=CASE WHEN %1<>0 "
                "THEN 0 ELSE 1 END").arg(readSource))) {
        reportDatabaseError(
            QStringLiteral("Could not preserve notification read state"),
            migrate.lastError());
        return false;
    }

    QSqlQuery index(m_database);
    if (!index.exec(
            "CREATE UNIQUE INDEX IF NOT EXISTS notifications_dedupe_key_idx "
            "ON notifications(dedupe_key) "
            "WHERE dedupe_key IS NOT NULL AND dedupe_key<>''")) {
        reportDatabaseError(
            QStringLiteral("Could not create notification deduplication index"),
            index.lastError());
        return false;
    }
    return true;
}

bool NotificationManager::reloadNotifications()
{
    QVariantList loaded;
    QSqlQuery read(m_database);
    if (!read.exec(
            "SELECT id,application,title,message,category,action_id,"
            "created_at,unread FROM notifications "
            "ORDER BY id DESC LIMIT 200")) {
        reportDatabaseError(
            QStringLiteral("Could not load notification history"),
            read.lastError());
        return false;
    }
    while (read.next()) {
        loaded.append(QVariantMap{
            {"id", read.value(0).toLongLong()},
            {"application", read.value(1).toString()},
            {"title", read.value(2).toString()},
            {"message", read.value(3).toString()},
            {"category", read.value(4).toString()},
            {"actionId", read.value(5).toString()},
            {"timestamp", read.value(6).toString()},
            {"unread", read.value(7).toBool()}
        });
    }
    m_notifications = loaded;
    emit notificationsChanged();
    return true;
}

void NotificationManager::reportDatabaseError(
    const QString &operation,
    const QSqlError &error
)
{
    m_lastError = operation;
    if (!error.text().isEmpty())
        m_lastError += QStringLiteral(": ") + error.text();
    emit errorOccurred(m_lastError);
}

QVariantList NotificationManager::notifications() const
{
    return m_notifications;
}

bool NotificationManager::doNotDisturb() const
{
    return m_doNotDisturb;
}

int NotificationManager::unreadCount() const
{
    int count = 0;
    for (const QVariant &item : m_notifications) {
        if (item.toMap().value("unread").toBool())
            ++count;
    }
    return count;
}

QString NotificationManager::lastError() const
{
    return m_lastError;
}

bool NotificationManager::addNotification(
    const QString &application,
    const QString &title,
    const QString &message,
    const QString &category,
    const QString &actionId,
    const QString &dedupeKey
)
{
    if (!m_database.isOpen()) {
        m_lastError = QStringLiteral("The notification database is unavailable.");
        emit errorOccurred(m_lastError);
        return false;
    }

    if (!m_database.transaction()) {
        reportDatabaseError(
            QStringLiteral("Could not begin notification persistence"),
            m_database.lastError());
        return false;
    }

    const QString timestamp =
        QDateTime::currentDateTimeUtc().toString(Qt::ISODate);
    QSqlQuery insert(m_database);
    insert.prepare(
        "INSERT OR IGNORE INTO notifications "
        "(application,title,message,category,action_id,created_at,unread,dedupe_key) "
        "VALUES (?,?,?,?,?,?,1,?)"
    );
    insert.addBindValue(application);
    insert.addBindValue(title);
    insert.addBindValue(message);
    insert.addBindValue(category);
    insert.addBindValue(actionId);
    insert.addBindValue(timestamp);
    insert.addBindValue(dedupeKey.isEmpty()
                            ? QVariant()
                            : QVariant(dedupeKey));
    if (!insert.exec()) {
        m_database.rollback();
        reportDatabaseError(
            QStringLiteral("Could not store notification"),
            insert.lastError());
        return false;
    }

    if (insert.numRowsAffected() == 0) {
        if (dedupeKey.isEmpty()) {
            m_database.rollback();
            reportDatabaseError(
                QStringLiteral("Notification was not inserted"),
                insert.lastError());
            return false;
        }
        QSqlQuery existing(m_database);
        existing.prepare(
            "SELECT id FROM notifications WHERE dedupe_key=?");
        existing.addBindValue(dedupeKey);
        if (!existing.exec() || !existing.next()) {
            m_database.rollback();
            reportDatabaseError(
                QStringLiteral("Could not confirm an existing notification"),
                existing.lastError());
            return false;
        }
        if (!m_database.commit()) {
            reportDatabaseError(
                QStringLiteral("Could not finish notification deduplication"),
                m_database.lastError());
            m_database.rollback();
            return false;
        }
        return true;
    }

    bool idOk = false;
    const qlonglong insertedId = insert.lastInsertId().toLongLong(&idOk);
    if (!idOk || insertedId <= 0) {
        m_database.rollback();
        m_lastError = QStringLiteral(
            "The notification database did not return a valid ID.");
        emit errorOccurred(m_lastError);
        return false;
    }

    QSqlQuery trim(m_database);
    if (!trim.exec(
            "DELETE FROM notifications WHERE id NOT IN "
            "(SELECT id FROM notifications ORDER BY id DESC LIMIT 200)")) {
        m_database.rollback();
        reportDatabaseError(
            QStringLiteral("Could not limit notification history"),
            trim.lastError());
        return false;
    }
    if (!m_database.commit()) {
        reportDatabaseError(
            QStringLiteral("Could not commit notification history"),
            m_database.lastError());
        m_database.rollback();
        return false;
    }

    QVariantMap notification{
        {"id", insertedId},
        {"application", application},
        {"title", title},
        {"message", message},
        {"category", category},
        {"actionId", actionId},
        {"timestamp", timestamp},
        {"unread", true}
    };
    m_notifications.prepend(notification);
    while (m_notifications.size() > maximumHistorySize)
        m_notifications.removeLast();
    emit notificationsChanged();

    if (!m_doNotDisturb)
        deliverToDesktop(insertedId, application, title, message);
    return true;
}

void NotificationManager::deliverToDesktop(
    qlonglong notificationId,
    const QString &application,
    const QString &title,
    const QString &message
)
{
    QDBusInterface notifications(
        "org.freedesktop.Notifications",
        "/org/freedesktop/Notifications",
        "org.freedesktop.Notifications",
        QDBusConnection::sessionBus()
    );
    QDBusPendingCallWatcher *watcher =
        new QDBusPendingCallWatcher(
            notifications.asyncCall(
                "Notify",
                application,
                quint32(0),
                QString(),
                title,
                message,
                QStringList(),
                QVariantMap(),
                5000
            ),
            this
        );
    auto completed = std::make_shared<bool>(false);
    auto *timeout = new QTimer(this);
    timeout->setSingleShot(true);
    timeout->setInterval(5000);
    connect(
        watcher,
        &QDBusPendingCallWatcher::finished,
        this,
        [this, watcher, timeout, completed, notificationId]() {
            if (*completed)
                return;
            *completed = true;
            timeout->stop();
            timeout->deleteLater();
            QDBusPendingReply<uint> reply(*watcher);
            watcher->deleteLater();
            if (reply.isError()) {
                emit deliveryError(
                    QStringLiteral("Desktop notification delivery failed: ")
                    + reply.error().message());
                return;
            }
            emit notificationDelivered(notificationId, reply.value());
        }
    );
    connect(
        timeout,
        &QTimer::timeout,
        this,
        [this, watcher, timeout, completed]() {
            if (*completed)
                return;
            *completed = true;
            emit deliveryError(
                QStringLiteral("Desktop notification delivery timed out."));
            watcher->deleteLater();
            timeout->deleteLater();
        }
    );
    timeout->start();
}

bool NotificationManager::dismissNotification(qlonglong id)
{
    if (id <= 0 || !m_database.isOpen()) {
        m_lastError = QStringLiteral("The notification ID or database is invalid.");
        emit errorOccurred(m_lastError);
        return false;
    }
    QSqlQuery remove(m_database);
    remove.prepare("DELETE FROM notifications WHERE id=?");
    remove.addBindValue(id);
    if (!remove.exec()) {
        reportDatabaseError(
            QStringLiteral("Could not dismiss notification"),
            remove.lastError());
        return false;
    }
    if (remove.numRowsAffected() != 1) {
        m_lastError = QStringLiteral(
            "Notification %1 is no longer in history.").arg(id);
        emit errorOccurred(m_lastError);
        return false;
    }
    for (qsizetype index = 0; index < m_notifications.size(); ++index) {
        if (m_notifications.at(index).toMap().value("id").toLongLong() == id) {
            m_notifications.removeAt(index);
            break;
        }
    }
    emit notificationsChanged();
    return true;
}

bool NotificationManager::clearAll()
{
    if (!m_database.isOpen()) {
        m_lastError = QStringLiteral("The notification database is unavailable.");
        emit errorOccurred(m_lastError);
        return false;
    }
    if (!m_database.transaction()) {
        reportDatabaseError(
            QStringLiteral("Could not begin clearing notification history"),
            m_database.lastError());
        return false;
    }
    QSqlQuery remove(m_database);
    if (!remove.exec("DELETE FROM notifications")) {
        m_database.rollback();
        reportDatabaseError(
            QStringLiteral("Could not clear notification history"),
            remove.lastError());
        return false;
    }
    if (!m_database.commit()) {
        reportDatabaseError(
            QStringLiteral("Could not commit clearing notification history"),
            m_database.lastError());
        m_database.rollback();
        return false;
    }
    m_notifications.clear();
    emit notificationsChanged();
    return true;
}

bool NotificationManager::setDoNotDisturb(bool enabled)
{
    QSettings settings(
        QSettings::NativeFormat,
        QSettings::UserScope,
        "Celestial",
        "Notifications"
    );
    settings.setValue("doNotDisturb", enabled);
    settings.sync();
    if (settings.status() != QSettings::NoError) {
        const bool previousValue = m_doNotDisturb;
        m_lastError = QStringLiteral(
            "Could not save Do Not Disturb preference.");
        settings.setValue("doNotDisturb", previousValue);
        settings.sync();
        emit errorOccurred(m_lastError);
        return false;
    }
    if (m_doNotDisturb != enabled) {
        m_doNotDisturb = enabled;
        emit doNotDisturbChanged();
    }
    return true;
}

bool NotificationManager::markAllRead()
{
    if (!m_database.isOpen()) {
        m_lastError = QStringLiteral("The notification database is unavailable.");
        emit errorOccurred(m_lastError);
        return false;
    }
    if (!m_database.transaction()) {
        reportDatabaseError(
            QStringLiteral("Could not begin marking notifications read"),
            m_database.lastError());
        return false;
    }
    QSqlQuery update(m_database);
    if (!update.exec("UPDATE notifications SET unread=0 WHERE unread<>0")) {
        m_database.rollback();
        reportDatabaseError(
            QStringLiteral("Could not mark notifications read"),
            update.lastError());
        return false;
    }
    if (!m_database.commit()) {
        reportDatabaseError(
            QStringLiteral("Could not commit read notification state"),
            m_database.lastError());
        m_database.rollback();
        return false;
    }
    for (qsizetype index = 0; index < m_notifications.size(); ++index) {
        QVariantMap item = m_notifications.at(index).toMap();
        item["unread"] = false;
        m_notifications[index] = item;
    }
    emit notificationsChanged();
    return true;
}

bool NotificationManager::activateAction(qlonglong notificationId)
{
    const auto notification = std::find_if(
        m_notifications.cbegin(),
        m_notifications.cend(),
        [notificationId](const QVariant &item) {
            return item.toMap().value("id").toLongLong() == notificationId;
        }
    );
    if (notification == m_notifications.cend()) {
        m_lastError = QStringLiteral("That notification is no longer available.");
        emit errorOccurred(m_lastError);
        return false;
    }

    const QString actionId = notification->toMap().value("actionId").toString();
    if (actionId != "open_calendar" && actionId != "open_notifications") {
        m_lastError = QStringLiteral(
            "This notification does not have a supported action.");
        emit errorOccurred(m_lastError);
        return false;
    }

    emit actionRequested(actionId);
    return true;
}
