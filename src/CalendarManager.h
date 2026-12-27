#pragma once

#include <QObject>
#include <QPointer>
#include <QSqlDatabase>
#include <QString>
#include <QStringList>
#include <QTimer>
#include <QVariantList>
#include <QVariantMap>

class NotificationManager;
class QDate;
class QDateTime;
class QSqlError;
class QSqlQuery;
class QTime;
class QTimeZone;

class CalendarManager : public QObject
{
    Q_OBJECT

    Q_PROPERTY(QVariantList events READ events NOTIFY eventsChanged)
    Q_PROPERTY(QVariantList upcoming READ upcoming NOTIFY eventsChanged)
    Q_PROPERTY(QString currentTimezone READ currentTimezone CONSTANT)
    Q_PROPERTY(QString lastError READ lastError NOTIFY errorOccurred)

public:
    explicit CalendarManager(QObject *parent = nullptr);
    CalendarManager(const QString &databasePath, QObject *parent = nullptr);
    ~CalendarManager() override;

    QVariantList events() const;
    QVariantList upcoming() const;
    QString currentTimezone() const;
    QString lastError() const;

    void setNotificationManager(NotificationManager *manager);

    Q_INVOKABLE QStringList monthGridDates(int year, int month) const;
    Q_INVOKABLE QVariantList eventsForDate(const QString &date);
    Q_INVOKABLE QVariantList eventsBetweenDates(
        const QString &firstDate,
        const QString &lastDate
    );
    Q_INVOKABLE QVariantList upcomingEvents(int limit = 20);
    Q_INVOKABLE bool createEvent(
        const QString &title,
        const QString &date,
        const QString &startTime,
        const QString &endTime,
        const QString &location,
        const QString &description,
        int reminderMinutes,
        const QString &repeatRule
    );
    Q_INVOKABLE bool updateEvent(
        int eventId,
        const QString &title,
        const QString &date,
        const QString &startTime,
        const QString &endTime,
        const QString &location,
        const QString &description,
        int reminderMinutes,
        const QString &repeatRule
    );
    Q_INVOKABLE bool deleteEvent(int eventId);
    Q_INVOKABLE int processDueReminders();

    Q_INVOKABLE static QVariantMap convertLocalDateTimeToUtc(
        const QString &date,
        const QString &time,
        const QString &timezone
    );

signals:
    void eventsChanged();
    void errorOccurred(const QString &message);
    void operationFinished(const QString &message);

private:
    bool openDatabase(const QString &databasePath);
    bool initializeSchema();
    bool validateEvent(
        const QString &title,
        const QString &date,
        const QString &startTime,
        const QString &endTime,
        int reminderMinutes,
        const QString &repeatRule,
        QString *startUtc,
        QString *endUtc
    );
    bool localDateTimeToUtc(
        const QDate &date,
        const QTime &time,
        const QTimeZone &zone,
        QDateTime *utc,
        QString *error
    ) const;
    QVariantMap eventFromQuery(const QSqlQuery &query) const;
    bool refreshEventLists();
    void reportDatabaseError(const QString &operation, const QSqlError &error);

    QSqlDatabase m_database;
    QString m_databasePath;
    QString m_connectionName;
    QString m_lastError;
    QVariantList m_events;
    QVariantList m_upcomingEvents;
    QPointer<NotificationManager> m_notificationManager;
    QTimer m_reminderTimer;
};
