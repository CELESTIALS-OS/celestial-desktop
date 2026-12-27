#include "CalendarManager.h"

#include "NotificationManager.h"

#include <QDate>
#include <QDateTime>
#include <QDir>
#include <QSet>
#include <QSqlError>
#include <QSqlQuery>
#include <QStandardPaths>
#include <QTime>
#include <QTimeZone>
#include <QUuid>
#include <QVariantMap>

namespace {

const QStringList allowedReminderMinutes{
    QStringLiteral("0"),
    QStringLiteral("5"),
    QStringLiteral("10"),
    QStringLiteral("15"),
    QStringLiteral("30"),
    QStringLiteral("60"),
    QStringLiteral("1440")
};

const QStringList allowedRepeatRules{
    QStringLiteral("none"),
    QStringLiteral("daily"),
    QStringLiteral("weekly"),
    QStringLiteral("monthly"),
    QStringLiteral("yearly")
};

QString formatUtc(const QDateTime &dateTime)
{
    return dateTime.toUTC().toString(Qt::ISODate);
}

bool convertLocalDateTime(
    const QDate &date,
    const QTime &time,
    const QTimeZone &zone,
    QDateTime *utc,
    QString *error
)
{
    if (!date.isValid() || !time.isValid() || !zone.isValid()) {
        *error = QStringLiteral("Date, time, or timezone is invalid.");
        return false;
    }

    const QDateTime wallClockAsUtc(date, time, QTimeZone::UTC);
    const QDateTime rangeStart = wallClockAsUtc.addSecs(-48 * 60 * 60);
    const QDateTime rangeEnd = wallClockAsUtc.addSecs(48 * 60 * 60);
    QSet<int> offsets{
        zone.offsetFromUtc(rangeStart),
        zone.offsetFromUtc(rangeEnd)
    };
    for (const QTimeZone::OffsetData &transition :
         zone.transitions(rangeStart, rangeEnd)) {
        offsets.insert(transition.offsetFromUtc);
    }

    QList<QDateTime> matches;
    for (int offset : offsets) {
        const QDateTime candidateUtc =
            QDateTime::fromMSecsSinceEpoch(
                wallClockAsUtc.toMSecsSinceEpoch()
                    - static_cast<qint64>(offset) * 1000,
                QTimeZone::UTC
            );
        const QDateTime candidateLocal = candidateUtc.toTimeZone(zone);
        if (candidateLocal.date() == date && candidateLocal.time() == time)
            matches.append(candidateUtc);
    }

    if (matches.isEmpty()) {
        *error = QStringLiteral(
            "That local time does not exist because of a timezone transition."
        );
        return false;
    }
    if (matches.size() > 1) {
        *error = QStringLiteral(
            "That local time is ambiguous because clocks change; choose another time."
        );
        return false;
    }

    *utc = matches.constFirst();
    return true;
}

QDate latestOccurrenceDate(
    const QDate &baseDate,
    const QDate &today,
    const QString &repeatRule
)
{
    if (today < baseDate)
        return {};
    if (repeatRule == "none")
        return baseDate;

    if (repeatRule == "daily")
        return baseDate.addDays(baseDate.daysTo(today));
    if (repeatRule == "weekly") {
        const qint64 weeks = baseDate.daysTo(today) / 7;
        return baseDate.addDays(weeks * 7);
    }
    if (repeatRule == "monthly") {
        const int months =
            (today.year() - baseDate.year()) * 12
            + today.month() - baseDate.month();
        QDate month = QDate(baseDate.year(), baseDate.month(), 1)
                          .addMonths(months);
        while (month >= QDate(baseDate.year(), baseDate.month(), 1)) {
            if (baseDate.day() <= month.daysInMonth()) {
                const QDate candidate(
                    month.year(), month.month(), baseDate.day());
                if (candidate <= today)
                    return candidate;
            }
            month = month.addMonths(-1);
        }
        return {};
    }
    if (repeatRule == "yearly") {
        for (int year = today.year(); year >= baseDate.year(); --year) {
            if (baseDate.day() <= QDate(year, baseDate.month(), 1).daysInMonth()) {
                const QDate candidate(year, baseDate.month(), baseDate.day());
                if (candidate >= baseDate && candidate <= today)
                    return candidate;
            }
        }
    }
    return {};
}

QDate previousOccurrenceDate(
    const QDate &date,
    const QDate &baseDate,
    const QString &repeatRule
)
{
    if (repeatRule == "daily")
        return date.addDays(-1);
    if (repeatRule == "weekly")
        return date.addDays(-7);
    if (repeatRule == "monthly") {
        QDate month = QDate(date.year(), date.month(), 1).addMonths(-1);
        while (month >= QDate(baseDate.year(), baseDate.month(), 1)) {
            if (baseDate.day() <= month.daysInMonth())
                return QDate(month.year(), month.month(), baseDate.day());
            month = month.addMonths(-1);
        }
    }
    if (repeatRule == "yearly") {
        for (int year = date.year() - 1; year >= baseDate.year(); --year) {
            if (baseDate.day() <= QDate(year, baseDate.month(), 1).daysInMonth())
                return QDate(year, baseDate.month(), baseDate.day());
        }
    }
    return {};
}

}

CalendarManager::CalendarManager(QObject *parent)
    : CalendarManager(QString(), parent)
{
}

CalendarManager::CalendarManager(
    const QString &databasePath,
    QObject *parent
)
    : QObject(parent),
      m_connectionName(
          QStringLiteral("celestial-calendar-%1")
              .arg(QUuid::createUuid().toString(QUuid::WithoutBraces)))
{
    openDatabase(databasePath);
    connect(
        &m_reminderTimer,
        &QTimer::timeout,
        this,
        &CalendarManager::processDueReminders
    );
    m_reminderTimer.setInterval(30000);
    m_reminderTimer.start();
}

CalendarManager::~CalendarManager()
{
    m_reminderTimer.stop();
    if (m_database.isValid()) {
        m_database.close();
        m_database = QSqlDatabase();
        QSqlDatabase::removeDatabase(m_connectionName);
    }
}

QString CalendarManager::currentTimezone() const
{
    return QString::fromUtf8(QTimeZone::systemTimeZoneId());
}

QString CalendarManager::lastError() const
{
    return m_lastError;
}

bool CalendarManager::openDatabase(const QString &databasePath)
{
    m_databasePath = databasePath;
    if (m_databasePath.isEmpty()) {
        const QString dataPath =
            QStandardPaths::writableLocation(
                QStandardPaths::AppDataLocation
            );
        if (dataPath.isEmpty() || !QDir().mkpath(dataPath)) {
            m_lastError = QStringLiteral(
                "Could not create the calendar data directory.");
            emit errorOccurred(m_lastError);
            return false;
        }
        m_databasePath = dataPath + QStringLiteral("/calendar.sqlite");
    } else if (m_databasePath != QStringLiteral(":memory:")) {
        const QFileInfo databaseInfo(m_databasePath);
        if (!QDir().mkpath(databaseInfo.absolutePath())) {
            m_lastError = QStringLiteral(
                "Could not create the calendar database directory.");
            emit errorOccurred(m_lastError);
            return false;
        }
    }

    m_database = QSqlDatabase::addDatabase("QSQLITE", m_connectionName);
    m_database.setDatabaseName(m_databasePath);
    if (!m_database.open()) {
        reportDatabaseError(
            QStringLiteral("Could not open the calendar database"),
            m_database.lastError());
        return false;
    }
    if (!initializeSchema())
        return false;

    refreshEventLists();
    processDueReminders();
    return true;
}

bool CalendarManager::initializeSchema()
{
    QSqlQuery query(m_database);
    if (!query.exec(
            "CREATE TABLE IF NOT EXISTS events ("
            "id INTEGER PRIMARY KEY AUTOINCREMENT,"
            "title TEXT NOT NULL,"
            "local_date TEXT NOT NULL,"
            "start_time TEXT NOT NULL,"
            "end_time TEXT NOT NULL,"
            "location TEXT,"
            "description TEXT,"
            "reminder_minutes INTEGER NOT NULL DEFAULT 0,"
            "repeat_rule TEXT NOT NULL DEFAULT 'none',"
            "start_utc TEXT NOT NULL,"
            "end_utc TEXT NOT NULL,"
            "timezone TEXT NOT NULL"
            ")")) {
        reportDatabaseError(
            QStringLiteral("Could not initialize the calendar events table"),
            query.lastError());
        return false;
    }

    if (!query.exec(
            "CREATE TABLE IF NOT EXISTS reminder_deliveries ("
            "event_id INTEGER NOT NULL,"
            "occurrence_start_utc TEXT NOT NULL,"
            "delivered_at_utc TEXT NOT NULL,"
            "PRIMARY KEY(event_id, occurrence_start_utc)"
            ")")) {
        reportDatabaseError(
            QStringLiteral("Could not initialize persistent reminders"),
            query.lastError());
        return false;
    }

    if (!query.exec(
            "CREATE INDEX IF NOT EXISTS events_start_utc_idx "
            "ON events(start_utc)")) {
        reportDatabaseError(
            QStringLiteral("Could not index calendar events"),
            query.lastError());
        return false;
    }

    return true;
}

QVariantList CalendarManager::events() const
{
    return m_events;
}

QVariantList CalendarManager::upcoming() const
{
    return m_upcomingEvents;
}

QStringList CalendarManager::monthGridDates(int year, int month) const
{
    QStringList dates;
    if (month < 1 || month > 12)
        return dates;

    const QDate firstDay(year, month, 1);
    if (!firstDay.isValid())
        return dates;

    const int mondayOffset = firstDay.dayOfWeek() - 1;
    const QDate gridStart = firstDay.addDays(-mondayOffset);
    dates.reserve(42);
    for (int index = 0; index < 42; ++index)
        dates.append(gridStart.addDays(index).toString(Qt::ISODate));
    return dates;
}

QVariantMap CalendarManager::eventFromQuery(const QSqlQuery &query) const
{
    return {
        {"id", query.value(0).toInt()},
        {"title", query.value(1).toString()},
        {"date", query.value(2).toString()},
        {"startTime", query.value(3).toString()},
        {"endTime", query.value(4).toString()},
        {"location", query.value(5).toString()},
        {"description", query.value(6).toString()},
        {"reminderMinutes", query.value(7).toInt()},
        {"repeatRule", query.value(8).toString()},
        {"startUtc", query.value(9).toString()},
        {"endUtc", query.value(10).toString()},
        {"timezone", query.value(11).toString()}
    };
}

QVariantList CalendarManager::eventsForDate(const QString &date)
{
    QVariantList result;
    if (!m_database.isOpen())
        return result;

    const QDate parsedDate = QDate::fromString(date, Qt::ISODate);
    if (!parsedDate.isValid() || parsedDate.toString(Qt::ISODate) != date) {
        m_lastError = QStringLiteral("The selected calendar date is invalid.");
        emit errorOccurred(m_lastError);
        return result;
    }

    QSqlQuery query(m_database);
    query.prepare(
        "SELECT id,title,local_date,start_time,end_time,location,description,"
        "reminder_minutes,repeat_rule,start_utc,end_utc,timezone "
        "FROM events WHERE local_date=? ORDER BY start_time,id"
    );
    query.addBindValue(date);
    if (!query.exec()) {
        reportDatabaseError(
            QStringLiteral("Could not load events for the selected date"),
            query.lastError());
        return result;
    }
    while (query.next())
        result.append(eventFromQuery(query));
    return result;
}

QVariantList CalendarManager::eventsBetweenDates(
    const QString &firstDate,
    const QString &lastDate
)
{
    QVariantList result;
    const QDate first = QDate::fromString(firstDate, Qt::ISODate);
    const QDate last = QDate::fromString(lastDate, Qt::ISODate);
    if (!first.isValid() || !last.isValid() || first > last) {
        m_lastError = QStringLiteral("The calendar date range is invalid.");
        emit errorOccurred(m_lastError);
        return result;
    }

    QSqlQuery query(m_database);
    query.prepare(
        "SELECT id,title,local_date,start_time,end_time,location,description,"
        "reminder_minutes,repeat_rule,start_utc,end_utc,timezone "
        "FROM events WHERE local_date BETWEEN ? AND ? ORDER BY local_date,start_time,id"
    );
    query.addBindValue(firstDate);
    query.addBindValue(lastDate);
    if (!query.exec()) {
        reportDatabaseError(
            QStringLiteral("Could not load events for the calendar grid"),
            query.lastError());
        return result;
    }
    while (query.next())
        result.append(eventFromQuery(query));
    return result;
}

QVariantList CalendarManager::upcomingEvents(int limit)
{
    QVariantList result;
    if (!m_database.isOpen())
        return result;

    limit = qBound(0, limit, 200);
    QSqlQuery query(m_database);
    query.prepare(
        "SELECT id,title,local_date,start_time,end_time,location,description,"
        "reminder_minutes,repeat_rule,start_utc,end_utc,timezone "
        "FROM events WHERE start_utc>=? ORDER BY start_utc,id LIMIT ?"
    );
    query.addBindValue(formatUtc(QDateTime::currentDateTimeUtc()));
    query.addBindValue(limit);
    if (!query.exec()) {
        reportDatabaseError(
            QStringLiteral("Could not load upcoming calendar events"),
            query.lastError());
        return result;
    }
    while (query.next())
        result.append(eventFromQuery(query));
    return result;
}

bool CalendarManager::refreshEventLists()
{
    if (!m_database.isOpen())
        return false;

    QVariantList newEvents;
    QSqlQuery allQuery(m_database);
    if (!allQuery.exec(
            "SELECT id,title,local_date,start_time,end_time,location,description,"
            "reminder_minutes,repeat_rule,start_utc,end_utc,timezone "
            "FROM events ORDER BY start_utc,id LIMIT 1000")) {
        reportDatabaseError(
            QStringLiteral("Could not refresh calendar events"),
            allQuery.lastError());
        return false;
    }
    while (allQuery.next())
        newEvents.append(eventFromQuery(allQuery));

    QVariantList newUpcoming;
    QSqlQuery upcomingQuery(m_database);
    upcomingQuery.prepare(
        "SELECT id,title,local_date,start_time,end_time,location,description,"
        "reminder_minutes,repeat_rule,start_utc,end_utc,timezone "
        "FROM events WHERE start_utc>=? ORDER BY start_utc,id LIMIT 10"
    );
    upcomingQuery.addBindValue(formatUtc(QDateTime::currentDateTimeUtc()));
    if (!upcomingQuery.exec()) {
        reportDatabaseError(
            QStringLiteral("Could not refresh upcoming calendar events"),
            upcomingQuery.lastError());
        return false;
    }
    while (upcomingQuery.next())
        newUpcoming.append(eventFromQuery(upcomingQuery));

    m_events = newEvents;
    m_upcomingEvents = newUpcoming;
    emit eventsChanged();
    return true;
}

bool CalendarManager::localDateTimeToUtc(
    const QDate &date,
    const QTime &time,
    const QTimeZone &zone,
    QDateTime *utc,
    QString *error
) const
{
    return convertLocalDateTime(date, time, zone, utc, error);
}

QVariantMap CalendarManager::convertLocalDateTimeToUtc(
    const QString &date,
    const QString &time,
    const QString &timezone
)
{
    QVariantMap result;
    const QDate parsedDate = QDate::fromString(date, "yyyy-MM-dd");
    const QTime parsedTime = QTime::fromString(time, "HH:mm");
    const QTimeZone zone(timezone.toUtf8());
    QDateTime utc;
    QString error;
    const bool valid =
        parsedDate.isValid()
        && parsedDate.toString("yyyy-MM-dd") == date
        && parsedTime.isValid()
        && parsedTime.toString("HH:mm") == time
        && convertLocalDateTime(
            parsedDate, parsedTime, zone, &utc, &error);
    result.insert("valid", valid);
    if (valid)
        result.insert("utc", formatUtc(utc));
    else if (error.isEmpty())
        result.insert("error", QStringLiteral("Date, time, or timezone is invalid."));
    else
        result.insert("error", error);
    return result;
}

bool CalendarManager::validateEvent(
    const QString &title,
    const QString &date,
    const QString &startTime,
    const QString &endTime,
    int reminderMinutes,
    const QString &repeatRule,
    QString *startUtc,
    QString *endUtc
)
{
    const QDate localDate = QDate::fromString(date, "yyyy-MM-dd");
    const QTime localStart = QTime::fromString(startTime, "HH:mm");
    const QTime localEnd = QTime::fromString(endTime, "HH:mm");
    if (title.trimmed().isEmpty()
        || !localDate.isValid()
        || localDate.toString("yyyy-MM-dd") != date
        || !localStart.isValid()
        || localStart.toString("HH:mm") != startTime
        || !localEnd.isValid()
        || localEnd.toString("HH:mm") != endTime) {
        m_lastError = QStringLiteral(
            "Enter a title, valid date, and valid start and end times.");
        emit errorOccurred(m_lastError);
        return false;
    }
    if (localEnd <= localStart) {
        m_lastError = QStringLiteral(
            "The event end time must be after its start time on the same date.");
        emit errorOccurred(m_lastError);
        return false;
    }
    if (!allowedReminderMinutes.contains(QString::number(reminderMinutes))) {
        m_lastError = QStringLiteral("The selected reminder interval is invalid.");
        emit errorOccurred(m_lastError);
        return false;
    }
    if (!allowedRepeatRules.contains(repeatRule)) {
        m_lastError = QStringLiteral("The selected repeat rule is invalid.");
        emit errorOccurred(m_lastError);
        return false;
    }

    const QTimeZone zone(QTimeZone::systemTimeZoneId());
    QDateTime start;
    QDateTime end;
    QString conversionError;
    if (!localDateTimeToUtc(
            localDate, localStart, zone, &start, &conversionError)
        || !localDateTimeToUtc(
            localDate, localEnd, zone, &end, &conversionError)) {
        m_lastError = conversionError;
        emit errorOccurred(m_lastError);
        return false;
    }
    if (end <= start) {
        m_lastError = QStringLiteral(
            "The selected times do not form a positive interval in this timezone.");
        emit errorOccurred(m_lastError);
        return false;
    }

    *startUtc = formatUtc(start);
    *endUtc = formatUtc(end);
    return true;
}

void CalendarManager::reportDatabaseError(
    const QString &operation,
    const QSqlError &error
)
{
    m_lastError = operation;
    if (!error.text().isEmpty())
        m_lastError += QStringLiteral(": ") + error.text();
    emit errorOccurred(m_lastError);
}

bool CalendarManager::createEvent(
    const QString &title,
    const QString &date,
    const QString &startTime,
    const QString &endTime,
    const QString &location,
    const QString &description,
    int reminderMinutes,
    const QString &repeatRule
)
{
    if (!m_database.isOpen()) {
        m_lastError = QStringLiteral("The calendar database is unavailable.");
        emit errorOccurred(m_lastError);
        return false;
    }
    QString startUtc;
    QString endUtc;
    if (!validateEvent(
            title, date, startTime, endTime, reminderMinutes, repeatRule,
            &startUtc, &endUtc))
        return false;

    if (!m_database.transaction()) {
        reportDatabaseError(
            QStringLiteral("Could not begin the event save"),
            m_database.lastError());
        return false;
    }
    QSqlQuery query(m_database);
    query.prepare(
        "INSERT INTO events "
        "(title,local_date,start_time,end_time,location,description,"
        "reminder_minutes,repeat_rule,start_utc,end_utc,timezone) "
        "VALUES (?,?,?,?,?,?,?,?,?,?,?)"
    );
    query.addBindValue(title.trimmed());
    query.addBindValue(date);
    query.addBindValue(startTime);
    query.addBindValue(endTime);
    query.addBindValue(location.trimmed());
    query.addBindValue(description);
    query.addBindValue(reminderMinutes);
    query.addBindValue(repeatRule);
    query.addBindValue(startUtc);
    query.addBindValue(endUtc);
    query.addBindValue(currentTimezone());
    if (!query.exec()) {
        m_database.rollback();
        reportDatabaseError(
            QStringLiteral("Could not save the calendar event"),
            query.lastError());
        return false;
    }
    bool idOk = false;
    const qlonglong insertedId = query.lastInsertId().toLongLong(&idOk);
    if (!idOk || insertedId <= 0) {
        m_database.rollback();
        m_lastError = QStringLiteral(
            "The calendar database did not return a valid event ID.");
        emit errorOccurred(m_lastError);
        return false;
    }
    if (!m_database.commit()) {
        reportDatabaseError(
            QStringLiteral("Could not commit the calendar event"),
            m_database.lastError());
        m_database.rollback();
        return false;
    }

    refreshEventLists();
    emit operationFinished(QStringLiteral("Event saved."));
    processDueReminders();
    return true;
}

bool CalendarManager::updateEvent(
    int eventId,
    const QString &title,
    const QString &date,
    const QString &startTime,
    const QString &endTime,
    const QString &location,
    const QString &description,
    int reminderMinutes,
    const QString &repeatRule
)
{
    if (eventId <= 0 || !m_database.isOpen()) {
        m_lastError = QStringLiteral("The event or calendar database is unavailable.");
        emit errorOccurred(m_lastError);
        return false;
    }
    QString startUtc;
    QString endUtc;
    if (!validateEvent(
            title, date, startTime, endTime, reminderMinutes, repeatRule,
            &startUtc, &endUtc))
        return false;

    if (!m_database.transaction()) {
        reportDatabaseError(
            QStringLiteral("Could not begin the event update"),
            m_database.lastError());
        return false;
    }
    QSqlQuery query(m_database);
    query.prepare(
        "UPDATE events SET title=?,local_date=?,start_time=?,end_time=?,"
        "location=?,description=?,reminder_minutes=?,repeat_rule=?,"
        "start_utc=?,end_utc=?,timezone=? WHERE id=?"
    );
    query.addBindValue(title.trimmed());
    query.addBindValue(date);
    query.addBindValue(startTime);
    query.addBindValue(endTime);
    query.addBindValue(location.trimmed());
    query.addBindValue(description);
    query.addBindValue(reminderMinutes);
    query.addBindValue(repeatRule);
    query.addBindValue(startUtc);
    query.addBindValue(endUtc);
    query.addBindValue(currentTimezone());
    query.addBindValue(eventId);
    if (!query.exec()) {
        m_database.rollback();
        reportDatabaseError(
            QStringLiteral("Could not update the calendar event"),
            query.lastError());
        return false;
    }
    if (query.numRowsAffected() != 1) {
        m_database.rollback();
        m_lastError = QStringLiteral("No calendar event with ID %1 exists.")
                          .arg(eventId);
        emit errorOccurred(m_lastError);
        return false;
    }
    if (!m_database.commit()) {
        reportDatabaseError(
            QStringLiteral("Could not commit the event update"),
            m_database.lastError());
        m_database.rollback();
        return false;
    }

    refreshEventLists();
    emit operationFinished(QStringLiteral("Event updated."));
    processDueReminders();
    return true;
}

bool CalendarManager::deleteEvent(int eventId)
{
    if (eventId <= 0 || !m_database.isOpen()) {
        m_lastError = QStringLiteral("The event or calendar database is unavailable.");
        emit errorOccurred(m_lastError);
        return false;
    }
    if (!m_database.transaction()) {
        reportDatabaseError(
            QStringLiteral("Could not begin the event deletion"),
            m_database.lastError());
        return false;
    }

    QSqlQuery remove(m_database);
    remove.prepare("DELETE FROM events WHERE id=?");
    remove.addBindValue(eventId);
    if (!remove.exec()) {
        m_database.rollback();
        reportDatabaseError(
            QStringLiteral("Could not delete the calendar event"),
            remove.lastError());
        return false;
    }
    if (remove.numRowsAffected() != 1) {
        m_database.rollback();
        m_lastError = QStringLiteral("No calendar event with ID %1 exists.")
                          .arg(eventId);
        emit errorOccurred(m_lastError);
        return false;
    }

    QSqlQuery removeReminders(m_database);
    removeReminders.prepare(
        "DELETE FROM reminder_deliveries WHERE event_id=?");
    removeReminders.addBindValue(eventId);
    if (!removeReminders.exec()) {
        m_database.rollback();
        reportDatabaseError(
            QStringLiteral("Could not clear reminders for the deleted event"),
            removeReminders.lastError());
        return false;
    }
    if (!m_database.commit()) {
        reportDatabaseError(
            QStringLiteral("Could not commit the event deletion"),
            m_database.lastError());
        m_database.rollback();
        return false;
    }

    refreshEventLists();
    emit operationFinished(QStringLiteral("Event deleted."));
    return true;
}

void CalendarManager::setNotificationManager(NotificationManager *manager)
{
    if (m_notificationManager == manager)
        return;
    if (m_notificationManager)
        disconnect(m_notificationManager, nullptr, this, nullptr);
    m_notificationManager = manager;
    if (m_notificationManager) {
        connect(
            m_notificationManager,
            &NotificationManager::errorOccurred,
            this,
            [this](const QString &message) {
                m_lastError = QStringLiteral("Reminder notification: ") + message;
                emit errorOccurred(m_lastError);
            }
        );
        processDueReminders();
    }
}

int CalendarManager::processDueReminders()
{
    if (!m_database.isOpen() || !m_notificationManager)
        return 0;

    QSqlQuery eventsQuery(m_database);
    if (!eventsQuery.exec(
            "SELECT id,title,local_date,start_time,reminder_minutes,"
            "repeat_rule,start_utc,timezone FROM events "
            "WHERE reminder_minutes>0 ORDER BY start_utc,id")) {
        reportDatabaseError(
            QStringLiteral("Could not load pending event reminders"),
            eventsQuery.lastError());
        return 0;
    }

    const QDateTime nowUtc = QDateTime::currentDateTimeUtc();
    int deliveredCount = 0;
    while (eventsQuery.next()) {
        const int eventId = eventsQuery.value(0).toInt();
        const QString title = eventsQuery.value(1).toString();
        const QDate baseDate =
            QDate::fromString(eventsQuery.value(2).toString(), "yyyy-MM-dd");
        const QTime startTime =
            QTime::fromString(eventsQuery.value(3).toString(), "HH:mm");
        const int reminderMinutes = eventsQuery.value(4).toInt();
        const QString repeatRule = eventsQuery.value(5).toString();
        const QDateTime baseStartUtc =
            QDateTime::fromString(eventsQuery.value(6).toString(), Qt::ISODate)
                .toUTC();
        const QTimeZone zone(eventsQuery.value(7).toString().toUtf8());
        if (!baseDate.isValid() || !startTime.isValid()
            || !baseStartUtc.isValid() || !zone.isValid()
            || !allowedRepeatRules.contains(repeatRule)
            || !allowedReminderMinutes.contains(
                QString::number(reminderMinutes))) {
            m_lastError = QStringLiteral(
                "An event has invalid saved reminder metadata (ID %1).")
                              .arg(eventId);
            emit errorOccurred(m_lastError);
            continue;
        }

        QDate candidateDate = latestOccurrenceDate(
            baseDate, nowUtc.toTimeZone(zone).date(), repeatRule);
        QDateTime dueOccurrenceStart;
        for (int attempt = 0; candidateDate.isValid() && attempt < 1000;
             ++attempt) {
            QDateTime occurrenceStartUtc;
            QString conversionError;
            bool validOccurrence = true;
            if (candidateDate == baseDate) {
                occurrenceStartUtc = baseStartUtc;
            } else {
                validOccurrence = localDateTimeToUtc(
                    candidateDate, startTime, zone,
                    &occurrenceStartUtc, &conversionError);
            }

            if (validOccurrence
                && occurrenceStartUtc.addSecs(-reminderMinutes * 60) <= nowUtc) {
                dueOccurrenceStart = occurrenceStartUtc;
                break;
            }
            if (repeatRule == "none")
                break;
            candidateDate = previousOccurrenceDate(
                candidateDate, baseDate, repeatRule);
        }
        if (!dueOccurrenceStart.isValid())
            continue;

        const QString occurrenceKey = formatUtc(dueOccurrenceStart);
        QSqlQuery exists(m_database);
        exists.prepare(
            "SELECT 1 FROM reminder_deliveries "
            "WHERE event_id=? AND occurrence_start_utc=?");
        exists.addBindValue(eventId);
        exists.addBindValue(occurrenceKey);
        if (!exists.exec()) {
            reportDatabaseError(
                QStringLiteral("Could not check reminder delivery state"),
                exists.lastError());
            continue;
        }
        if (exists.next())
            continue;

        const QString notificationDedupeKey =
            QStringLiteral("calendar-reminder:%1:%2")
                .arg(eventId)
                .arg(occurrenceKey);
        const QString notificationText =
            QStringLiteral("%1 at %2 on %3")
                .arg(title,
                     startTime.toString("HH:mm"),
                     candidateDate.toString("yyyy-MM-dd"));
        if (!m_notificationManager->addNotification(
                QStringLiteral("Calendar"),
                QStringLiteral("Event reminder"),
                notificationText,
                QStringLiteral("calendar"),
                QStringLiteral("open_calendar"),
                notificationDedupeKey)) {
            continue;
        }

        QSqlQuery markDelivered(m_database);
        markDelivered.prepare(
            "INSERT OR IGNORE INTO reminder_deliveries "
            "(event_id,occurrence_start_utc,delivered_at_utc) "
            "VALUES (?,?,?)");
        markDelivered.addBindValue(eventId);
        markDelivered.addBindValue(occurrenceKey);
        markDelivered.addBindValue(formatUtc(nowUtc));
        if (!markDelivered.exec()) {
            reportDatabaseError(
                QStringLiteral("Could not persist reminder delivery state"),
                markDelivered.lastError());
            continue;
        }
        if (markDelivered.numRowsAffected() == 1)
            ++deliveredCount;
    }
    return deliveredCount;
}
