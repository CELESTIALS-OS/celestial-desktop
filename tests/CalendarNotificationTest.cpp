#include "CalendarManager.h"
#include "NotificationManager.h"

#include <QDate>
#include <QDateTime>
#include <QDBusConnection>
#include <QDBusContext>
#include <QDir>
#include <QFileInfo>
#include <QSqlDatabase>
#include <QSqlQuery>
#include <QTemporaryDir>
#include <QTimeZone>
#include <QSignalSpy>
#include <QtTest>
#include <QUuid>

namespace {

class MockNotificationService : public QObject, protected QDBusContext
{
    Q_OBJECT
    Q_CLASSINFO("D-Bus Interface", "org.freedesktop.Notifications")

public slots:
    uint Notify(
        const QString &,
        uint,
        const QString &,
        const QString &,
        const QString &,
        const QStringList &,
        const QVariantMap &,
        int
    )
    {
        sendErrorReply(
            QStringLiteral("org.freedesktop.Notifications.Error.Failed"),
            QStringLiteral("mocked notification delivery failure"));
        return 0;
    }
};

QString databasePath(const QTemporaryDir &directory, const QString &name)
{
    return directory.filePath(name + QStringLiteral(".sqlite"));
}

bool executeSql(const QString &path, const QStringList &statements)
{
    const QString connectionName =
        QStringLiteral("test-sql-%1")
            .arg(QUuid::createUuid().toString(QUuid::WithoutBraces));
    bool success = true;
    {
        QSqlDatabase database =
            QSqlDatabase::addDatabase("QSQLITE", connectionName);
        database.setDatabaseName(path);
        if (!database.open())
            success = false;
        if (success) {
            QSqlQuery query(database);
            for (const QString &statement : statements) {
                if (!query.exec(statement)) {
                    success = false;
                    break;
                }
            }
        }
        database.close();
    }
    QSqlDatabase::removeDatabase(connectionName);
    return success;
}

QStringList notificationSchema()
{
    return {
        "CREATE TABLE IF NOT EXISTS notifications ("
        "id INTEGER PRIMARY KEY AUTOINCREMENT,"
        "application TEXT,title TEXT,message TEXT,category TEXT,"
        "action_id TEXT,created_at TEXT,unread INTEGER NOT NULL DEFAULT 1,"
        "dedupe_key TEXT)",
        "CREATE UNIQUE INDEX IF NOT EXISTS notifications_dedupe_key_idx "
        "ON notifications(dedupe_key) "
        "WHERE dedupe_key IS NOT NULL AND dedupe_key<>''"
    };
}

}

class CalendarNotificationTest : public QObject
{
    Q_OBJECT

private slots:
    void calendarCrudPersistenceAndMissingIds();
    void calendarValidationAndSixWeekGrid();
    void localTimezoneGapAndFold();
    void remindersRecoverWithoutDuplicates();
    void notificationPersistenceDndAndActions();
    void notificationLegacySchemaMigratesWithoutLosingHistory();
    void notificationDatabaseFailuresPreserveMemory();
    void notificationDeliveryFailureIsReported();
};

void CalendarNotificationTest::calendarCrudPersistenceAndMissingIds()
{
    QTemporaryDir directory;
    QVERIFY(directory.isValid());
    const QString path = databasePath(directory, "calendar");
    const QString date =
        QDate::currentDate().addDays(30).toString("yyyy-MM-dd");
    int eventId = 0;
    {
        CalendarManager manager(path);
        QSignalSpy changed(&manager, &CalendarManager::eventsChanged);
        QVERIFY(manager.createEvent(
            "Planning", date, "09:00", "10:00", "Office", "Initial",
            10, "none"));
        QCOMPARE(manager.events().size(), 1);
        QCOMPARE(manager.eventsForDate(date).size(), 1);
        QVERIFY(!manager.upcoming().isEmpty());
        QVERIFY(changed.count() > 0);
        eventId = manager.events().first().toMap().value("id").toInt();
        QVERIFY(eventId > 0);
    }
    {
        CalendarManager reopened(path);
        QCOMPARE(reopened.events().size(), 1);
        const QVariantMap saved = reopened.events().first().toMap();
        QCOMPARE(saved.value("title").toString(), QString("Planning"));
        QVERIFY(reopened.updateEvent(
            eventId, "Updated", date, "11:00", "12:00", "Remote",
            "Edited", 15, "weekly"));
        QCOMPARE(
            reopened.events().first().toMap().value("repeatRule").toString(),
            QString("weekly"));
        QVERIFY(reopened.deleteEvent(eventId));
        QVERIFY(reopened.events().isEmpty());
        QSignalSpy errors(&reopened, &CalendarManager::errorOccurred);
        QVERIFY(!reopened.updateEvent(
            eventId + 999, "Missing", date, "11:00", "12:00", "", "",
            0, "none"));
        QVERIFY(!reopened.deleteEvent(eventId));
        QVERIFY(errors.count() >= 2);
    }
}

void CalendarNotificationTest::calendarValidationAndSixWeekGrid()
{
    QTemporaryDir directory;
    QVERIFY(directory.isValid());
    CalendarManager manager(databasePath(directory, "calendar"));

    QVERIFY(!manager.createEvent(
        "Invalid", "2024-02-30", "09:00", "10:00", "", "", 10, "none"));
    QVERIFY(!manager.createEvent(
        "Invalid", "2024-02-29", "09:30", "09:00", "", "", 10, "none"));
    QVERIFY(!manager.createEvent(
        "Invalid", "2024-02-29", "09:00", "10:00", "", "", 7, "none"));
    QVERIFY(!manager.createEvent(
        "Invalid", "2024-02-29", "09:00", "10:00", "", "", 10, "hourly"));

    const QStringList dates = manager.monthGridDates(2024, 7);
    QCOMPARE(dates.size(), 42);
    QCOMPARE(dates.first(), QString("2024-07-01"));
    QCOMPARE(QDate::fromString(dates.first(), "yyyy-MM-dd").dayOfWeek(), 1);
    QCOMPARE(dates.last(), QString("2024-08-11"));
    const QStringList february = manager.monthGridDates(2021, 2);
    QCOMPARE(february.size(), 42);
    QCOMPARE(february.first(), QString("2021-02-01"));
    QCOMPARE(manager.monthGridDates(2024, 13).size(), 0);
}

void CalendarNotificationTest::localTimezoneGapAndFold()
{
    const QVariantMap gap = CalendarManager::convertLocalDateTimeToUtc(
        "2024-03-10", "02:30", "America/New_York");
    QVERIFY(!gap.value("valid").toBool());
    QVERIFY(gap.value("error").toString().contains("does not exist"));

    const QVariantMap fold = CalendarManager::convertLocalDateTimeToUtc(
        "2024-11-03", "01:30", "America/New_York");
    QVERIFY(!fold.value("valid").toBool());
    QVERIFY(fold.value("error").toString().contains("ambiguous"));

    const QVariantMap normal = CalendarManager::convertLocalDateTimeToUtc(
        "2024-11-03", "03:30", "America/New_York");
    QVERIFY(normal.value("valid").toBool());
    QVERIFY(QDateTime::fromString(
                normal.value("utc").toString(), Qt::ISODate).isValid());
}

void CalendarNotificationTest::remindersRecoverWithoutDuplicates()
{
    QTemporaryDir directory;
    QVERIFY(directory.isValid());
    const QString calendarPath = databasePath(directory, "calendar");
    const QString notificationPath = databasePath(directory, "notifications");
    const QString date =
        QDate::currentDate().addDays(-1).toString("yyyy-MM-dd");

    {
        NotificationManager notifications(notificationPath);
        QVERIFY(notifications.setDoNotDisturb(true));
        CalendarManager calendar(calendarPath);
        calendar.setNotificationManager(&notifications);
        QVERIFY(calendar.createEvent(
            "Overdue", date, "09:00", "10:00", "", "", 5, "none"));
        QCOMPARE(notifications.notifications().size(), 1);
        QCOMPARE(calendar.processDueReminders(), 0);
    }

    {
        NotificationManager notifications(notificationPath);
        QVERIFY(notifications.doNotDisturb());
        CalendarManager calendar(calendarPath);
        calendar.setNotificationManager(&notifications);
        QCOMPARE(notifications.notifications().size(), 1);
        QCOMPARE(calendar.processDueReminders(), 0);
        QCOMPARE(notifications.notifications().size(), 1);
    }
}

void CalendarNotificationTest::notificationPersistenceDndAndActions()
{
    QTemporaryDir directory;
    QVERIFY(directory.isValid());
    const QString path = databasePath(directory, "notifications");
    int notificationId = 0;
    {
        NotificationManager manager(path);
        QVERIFY(manager.setDoNotDisturb(true));
        QVERIFY(manager.addNotification(
            "Calendar", "Reminder", "Details", "calendar",
            "open_calendar", "reminder:unique"));
        QCOMPARE(manager.notifications().size(), 1);
        QCOMPARE(manager.unreadCount(), 1);
        notificationId =
            manager.notifications().first().toMap().value("id").toInt();
        QVERIFY(notificationId > 0);

        QSignalSpy actions(&manager, &NotificationManager::actionRequested);
        QVERIFY(manager.activateAction(notificationId));
        QCOMPARE(actions.count(), 1);
        QCOMPARE(actions.first().first().toString(), QString("open_calendar"));
        QVERIFY(manager.markAllRead());
        QCOMPARE(manager.unreadCount(), 0);
        QVERIFY(manager.addNotification(
            "Calendar", "Reminder", "Details", "calendar",
            "open_calendar", "reminder:unique"));
        QCOMPARE(manager.notifications().size(), 1);
        QVERIFY(manager.dismissNotification(notificationId));
        QVERIFY(manager.notifications().isEmpty());
    }
    {
        NotificationManager reopened(path);
        QVERIFY(reopened.doNotDisturb());
        QVERIFY(reopened.notifications().isEmpty());
        QVERIFY(reopened.addNotification(
            "Test", "Unsafe", "Ignored action", "test",
            "run_shell_command"));
        const int id =
            reopened.notifications().first().toMap().value("id").toInt();
        QSignalSpy actions(&reopened, &NotificationManager::actionRequested);
        QVERIFY(!reopened.activateAction(id));
        QCOMPARE(actions.count(), 0);
        QVERIFY(reopened.clearAll());
        QVERIFY(reopened.notifications().isEmpty());
    }
}

void CalendarNotificationTest::notificationDatabaseFailuresPreserveMemory()
{
    QTemporaryDir directory;
    QVERIFY(directory.isValid());
    const QString path = databasePath(directory, "notifications");
    QVERIFY(executeSql(path, notificationSchema()));

    NotificationManager manager(path);
    QVERIFY(manager.setDoNotDisturb(true));
    QVERIFY(manager.addNotification(
        "Test", "Existing", "Keep this", "test", ""));
    const QVariantList before = manager.notifications();
    QVERIFY(executeSql(path, {
        "CREATE TRIGGER reject_insert BEFORE INSERT ON notifications "
        "BEGIN SELECT RAISE(FAIL, 'insert blocked'); END",
        "CREATE TRIGGER reject_delete BEFORE DELETE ON notifications "
        "BEGIN SELECT RAISE(FAIL, 'delete blocked'); END",
        "CREATE TRIGGER reject_update BEFORE UPDATE ON notifications "
        "BEGIN SELECT RAISE(FAIL, 'update blocked'); END"
    }));

    QSignalSpy errors(&manager, &NotificationManager::errorOccurred);
    QVERIFY(!manager.addNotification(
        "Test", "Failed", "Not stored", "test", ""));
    QCOMPARE(manager.notifications(), before);
    QVERIFY(!manager.dismissNotification(
        before.first().toMap().value("id").toInt()));
    QCOMPARE(manager.notifications(), before);
    QVERIFY(!manager.clearAll());
    QCOMPARE(manager.notifications(), before);
    QVERIFY(!manager.markAllRead());
    QCOMPARE(manager.notifications(), before);
    QVERIFY(errors.count() >= 4);
}

void CalendarNotificationTest::notificationLegacySchemaMigratesWithoutLosingHistory()
{
    QTemporaryDir directory;
    QVERIFY(directory.isValid());
    const QString path = databasePath(directory, "legacy-notifications");
    QVERIFY(executeSql(path, {
        "CREATE TABLE notifications ("
        "id INTEGER PRIMARY KEY AUTOINCREMENT,"
        "app_name TEXT,title TEXT,message TEXT,timestamp TEXT,"
        "\"read\" INTEGER,action_id TEXT)",
        "INSERT INTO notifications "
        "(id,app_name,title,message,timestamp,\"read\",action_id) "
        "VALUES (41,'Legacy App','Saved title','Saved message',"
        "'2020-01-02T03:04:05Z',1,'open_calendar')"
    }));

    {
        NotificationManager manager(path);
        QCOMPARE(manager.notifications().size(), 1);
        const QVariantMap migrated = manager.notifications().first().toMap();
        QCOMPARE(migrated.value("id").toLongLong(), qlonglong(41));
        QCOMPARE(migrated.value("application").toString(), QString("Legacy App"));
        QCOMPARE(migrated.value("title").toString(), QString("Saved title"));
        QCOMPARE(migrated.value("message").toString(), QString("Saved message"));
        QCOMPARE(migrated.value("timestamp").toString(),
                 QString("2020-01-02T03:04:05Z"));
        QVERIFY(!migrated.value("unread").toBool());
    }
    QVERIFY(executeSql(path, {
        "UPDATE notifications SET unread=1 WHERE id=41"
    }));
    NotificationManager reopened(path);
    QVERIFY(reopened.notifications().first().toMap().value("unread").toBool());
}

void CalendarNotificationTest::notificationDeliveryFailureIsReported()
{
    QTemporaryDir directory;
    QVERIFY(directory.isValid());
    QDBusConnection bus = QDBusConnection::sessionBus();
    MockNotificationService service;
    QVERIFY(bus.registerService("org.freedesktop.Notifications"));
    QVERIFY(bus.registerObject(
        "/org/freedesktop/Notifications",
        &service,
        QDBusConnection::ExportAllSlots));

    NotificationManager manager(databasePath(directory, "notifications"));
    QVERIFY(manager.setDoNotDisturb(false));
    QSignalSpy errors(&manager, &NotificationManager::deliveryError);
    QVERIFY(manager.addNotification(
        "Test", "Delivery", "Expected failure with no notification service",
        "test", ""));
    QTRY_VERIFY_WITH_TIMEOUT(errors.count() > 0, 3000);
    QCOMPARE(manager.notifications().size(), 1);
    bus.unregisterObject("/org/freedesktop/Notifications");
    QVERIFY(bus.unregisterService("org.freedesktop.Notifications"));
}

int main(int argc, char **argv)
{
    QTemporaryDir configDirectory;
    if (!configDirectory.isValid())
        return 2;
    qputenv("XDG_CONFIG_HOME", configDirectory.path().toUtf8());
    QCoreApplication application(argc, argv);
    CalendarNotificationTest test;
    return QTest::qExec(&test, argc, argv);
}

#include "CalendarNotificationTest.moc"
