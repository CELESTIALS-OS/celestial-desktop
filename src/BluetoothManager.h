#pragma once

#include <QObject>
#include <QString>
#include <QVariantList>
#include <QTimer>
#include <QDBusConnection>
#include <QDBusPendingCall>
#include <QDBusPendingCallWatcher>
#include <QDBusObjectPath>
#include <QHash>
#include <QMap>
#include <QPointer>
#include <QSet>

using BluezInterfaces = QMap<QString, QVariantMap>;
using BluezManagedObjects = QMap<QDBusObjectPath, BluezInterfaces>;

Q_DECLARE_METATYPE(BluezInterfaces)
Q_DECLARE_METATYPE(BluezManagedObjects)

class BluetoothManager : public QObject
{
    Q_OBJECT

    Q_PROPERTY(bool bluetoothEnabled READ bluetoothEnabled NOTIFY updated)
    Q_PROPERTY(bool discovering READ discovering NOTIFY updated)
    Q_PROPERTY(QVariantList devices READ devices NOTIFY updated)
    Q_PROPERTY(bool adapterAvailable READ adapterAvailable NOTIFY updated)
    Q_PROPERTY(bool busy READ busy NOTIFY updated)
    Q_PROPERTY(QString lastError READ lastError NOTIFY errorOccurred)

public:
    explicit BluetoothManager(QObject *parent = nullptr);
    ~BluetoothManager() override;

    bool bluetoothEnabled() const;
    bool discovering() const;
    QVariantList devices() const;
    bool adapterAvailable() const;
    bool busy() const;
    QString lastError() const;

    Q_INVOKABLE void refresh();
    Q_INVOKABLE void setBluetoothEnabled(bool enabled);
    Q_INVOKABLE void startDiscovery();
    Q_INVOKABLE void stopDiscovery();
    Q_INVOKABLE void pairDevice(const QString &devicePath);
    Q_INVOKABLE void connectDevice(const QString &devicePath);
    Q_INVOKABLE void disconnectDevice(const QString &devicePath);
    Q_INVOKABLE void forgetDevice(const QString &devicePath);
    Q_INVOKABLE bool deviceBusy(const QString &devicePath) const;

signals:
    void updated();
    void errorOccurred(const QString &message);

private slots:
    void propertiesChanged(
        const QString &interfaceName,
        const QVariantMap &changedProperties,
        const QStringList &invalidatedProperties
    );
    void interfacesAdded(
        const QDBusObjectPath &objectPath,
        const BluezInterfaces &interfaces
    );
    void interfacesRemoved(
        const QDBusObjectPath &objectPath,
        const QStringList &interfaces
    );

private:
    void refreshDevices();
    void discoverAdapter();
    void startOperation(
        const QDBusPendingCall &pending,
        const QString &operationName,
        const QString &devicePath = {},
        const QString &operationAdapterPath = {}
    );
    void finishOperation(
        quint64 operationId,
        const QString &errorMessage = {}
    );
    void cancelOperationsForPath(
        const QString &path,
        const QString &errorMessage,
        bool adapterPath
    );

    struct PendingOperation;

    QDBusConnection bus = QDBusConnection::systemBus();
    QTimer refreshTimer;

    QString adapterPath;
    QSet<QString> m_busyDevicePaths;
    QHash<quint64, PendingOperation *> m_pendingOperations;
    quint64 m_nextOperationId = 1;

    bool m_bluetoothEnabled = false;
    bool m_discovering = false;
    bool m_adapterAvailable = false;
    bool m_busy = false;
    QString m_lastError;
    QVariantList m_devices;
};
