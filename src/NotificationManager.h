#pragma once

#include <QObject>
#include <QSqlDatabase>
#include <QString>
#include <QVariantList>

class QSqlError;

class NotificationManager : public QObject
{
    Q_OBJECT

    Q_PROPERTY(QVariantList notifications READ notifications NOTIFY notificationsChanged)
    Q_PROPERTY(bool doNotDisturb READ doNotDisturb NOTIFY doNotDisturbChanged)
    Q_PROPERTY(int unreadCount READ unreadCount NOTIFY notificationsChanged)
    Q_PROPERTY(QString lastError READ lastError NOTIFY errorOccurred)

public:
    explicit NotificationManager(QObject *parent = nullptr);
    NotificationManager(const QString &databasePath, QObject *parent = nullptr);
    ~NotificationManager() override;

    QVariantList notifications() const;
    bool doNotDisturb() const;
    int unreadCount() const;
    QString lastError() const;

    Q_INVOKABLE bool addNotification(
        const QString &application,
        const QString &title,
        const QString &message,
        const QString &category,
        const QString &actionId,
        const QString &dedupeKey = {}
    );
    Q_INVOKABLE bool dismissNotification(qlonglong id);
    Q_INVOKABLE bool clearAll();
    Q_INVOKABLE bool setDoNotDisturb(bool enabled);
    Q_INVOKABLE bool markAllRead();
    Q_INVOKABLE bool activateAction(qlonglong notificationId);

signals:
    void notificationsChanged();
    void doNotDisturbChanged();
    void errorOccurred(const QString &message);
    void deliveryError(const QString &message);
    void notificationDelivered(qlonglong notificationId, uint daemonId);
    void actionRequested(const QString &actionId);

private:
    bool openDatabase(const QString &databasePath);
    bool initializeSchema();
    bool reloadNotifications();
    void reportDatabaseError(const QString &operation, const QSqlError &error);
    void deliverToDesktop(
        qlonglong notificationId,
        const QString &application,
        const QString &title,
        const QString &message
    );

    QSqlDatabase m_database;
    QString m_databasePath;
    QString m_connectionName;
    QString m_lastError;
    QVariantList m_notifications;
    bool m_doNotDisturb = false;
};
