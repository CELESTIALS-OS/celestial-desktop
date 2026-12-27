#include "BluetoothManager.h"

#include <QDBusInterface>
#include <QDBusReply>
#include <QDBusMessage>
#include <QDBusArgument>
#include <QDBusVariant>
#include <QDBusObjectPath>
#include <QVariantMap>
#include <QMap>
#include <QDebug>
#include <QDBusPendingCall>
#include <QDBusPendingReply>
#include <QTimer>
#include <QDBusMetaType>
#include <algorithm>

static const QString BLUEZ_SERVICE = "org.bluez";
static const QString ADAPTER_INTERFACE = "org.bluez.Adapter1";
static const QString DEVICE_INTERFACE = "org.bluez.Device1";
static const QString PROPERTIES_INTERFACE =
    "org.freedesktop.DBus.Properties";
static const QString OBJECT_MANAGER_INTERFACE =
    "org.freedesktop.DBus.ObjectManager";

struct BluetoothManager::PendingOperation
{
    quint64 id = 0;
    QString operationName;
    QString devicePath;
    QString adapterPath;
    QPointer<QDBusPendingCallWatcher> watcher;
    QPointer<QTimer> timeout;
};

BluetoothManager::BluetoothManager(QObject *parent)
    : QObject(parent)
{
    qDBusRegisterMetaType<BluezInterfaces>();
    qDBusRegisterMetaType<BluezManagedObjects>();

    bus.connect(
        BLUEZ_SERVICE,
        "/",
        OBJECT_MANAGER_INTERFACE,
        "InterfacesAdded",
        this,
        SLOT(interfacesAdded(QDBusObjectPath,BluezInterfaces))
    );

    bus.connect(
        BLUEZ_SERVICE,
        "/",
        OBJECT_MANAGER_INTERFACE,
        "InterfacesRemoved",
        this,
        SLOT(interfacesRemoved(QDBusObjectPath,QStringList))
    );

    connect(
        &refreshTimer,
        &QTimer::timeout,
        this,
        &BluetoothManager::refresh
    );
    refreshTimer.start(3000);

    discoverAdapter();
    refresh();
}

BluetoothManager::~BluetoothManager()
{
    for (PendingOperation *operation : m_pendingOperations) {
        if (operation->timeout)
            operation->timeout->stop();
        if (operation->watcher)
            QObject::disconnect(operation->watcher, nullptr, this, nullptr);
        delete operation;
    }
    m_pendingOperations.clear();
}

void BluetoothManager::discoverAdapter()
{
    QDBusInterface manager(
        BLUEZ_SERVICE,
        "/",
        OBJECT_MANAGER_INTERFACE,
        bus
    );

    QDBusPendingCall pending =
        manager.asyncCall("GetManagedObjects");
    QDBusPendingCallWatcher *watcher =
        new QDBusPendingCallWatcher(pending, this);

    connect(
        watcher,
        &QDBusPendingCallWatcher::finished,
        this,
        [this, watcher]() {
            QDBusPendingReply<BluezManagedObjects> reply(*watcher);
            watcher->deleteLater();

            if (reply.isError()) {
                m_adapterAvailable = false;
                adapterPath.clear();
                m_bluetoothEnabled = false;
                m_discovering = false;
                m_devices.clear();
                m_lastError = "Could not query Bluetooth adapters.";
                emit errorOccurred(m_lastError);
                emit updated();
                return;
            }

            const BluezManagedObjects objects = reply.value();
            QString previousAdapter = adapterPath;
            adapterPath.clear();

            for (auto it = objects.cbegin();
                 it != objects.cend();
                 ++it) {
                const BluezInterfaces &interfaces = it.value();
                if (interfaces.contains(ADAPTER_INTERFACE)) {
                    adapterPath = it.key().path();
                    break;
                }
            }

            m_adapterAvailable = !adapterPath.isEmpty();

            if (!m_adapterAvailable) {
                if (!previousAdapter.isEmpty()) {
                    cancelOperationsForPath(
                        previousAdapter,
                        "Bluetooth adapter was removed.",
                        true
                    );
                }
                m_bluetoothEnabled = false;
                m_discovering = false;
                m_devices.clear();
                emit updated();
                return;
            }

            if (adapterPath != previousAdapter) {
                bus.disconnect(
                    BLUEZ_SERVICE,
                    previousAdapter,
                    PROPERTIES_INTERFACE,
                    "PropertiesChanged",
                    this,
                    SLOT(propertiesChanged(QString,QVariantMap,QStringList))
                );
                if (!previousAdapter.isEmpty()) {
                    cancelOperationsForPath(
                        previousAdapter,
                        "Bluetooth adapter was removed.",
                        true
                    );
                }
            }

            bus.connect(
                BLUEZ_SERVICE,
                adapterPath,
                PROPERTIES_INTERFACE,
                "PropertiesChanged",
                this,
                SLOT(propertiesChanged(QString,QVariantMap,QStringList))
            );

            refresh();
        }
    );
}

bool BluetoothManager::bluetoothEnabled() const
{
    return m_bluetoothEnabled;
}

bool BluetoothManager::discovering() const
{
    return m_discovering;
}

QVariantList BluetoothManager::devices() const
{
    return m_devices;
}

bool BluetoothManager::adapterAvailable() const
{
    return m_adapterAvailable;
}

bool BluetoothManager::busy() const
{
    return m_busy;
}

QString BluetoothManager::lastError() const
{
    return m_lastError;
}

bool BluetoothManager::deviceBusy(const QString &devicePath) const
{
    return m_busyDevicePaths.contains(devicePath);
}

void BluetoothManager::refresh()
{
    if (adapterPath.isEmpty()) {
        discoverAdapter();
        return;
    }

    QDBusInterface adapter(
        BLUEZ_SERVICE,
        adapterPath,
        PROPERTIES_INTERFACE,
        bus
    );

    if (!adapter.isValid()) {
        m_adapterAvailable = false;
        m_bluetoothEnabled = false;
        m_discovering = false;
        m_devices.clear();
        emit updated();
        return;
    }

    QDBusPendingCall poweredPending =
        adapter.asyncCall(
            "Get",
            ADAPTER_INTERFACE,
            "Powered"
        );
    QDBusPendingCallWatcher *poweredWatcher =
        new QDBusPendingCallWatcher(poweredPending, this);

    connect(
        poweredWatcher,
        &QDBusPendingCallWatcher::finished,
        this,
        [this, poweredWatcher]() {
            QDBusPendingReply<QDBusVariant> reply(*poweredWatcher);
            poweredWatcher->deleteLater();

            if (!reply.isError()) {
                m_bluetoothEnabled =
                    reply.value().variant().toBool();
                emit updated();
            }
        }
    );

    QDBusPendingCall discoveringPending =
        adapter.asyncCall(
            "Get",
            ADAPTER_INTERFACE,
            "Discovering"
        );
    QDBusPendingCallWatcher *discoveringWatcher =
        new QDBusPendingCallWatcher(discoveringPending, this);

    connect(
        discoveringWatcher,
        &QDBusPendingCallWatcher::finished,
        this,
        [this, discoveringWatcher]() {
            QDBusPendingReply<QDBusVariant> reply(*discoveringWatcher);
            discoveringWatcher->deleteLater();

            if (!reply.isError()) {
                m_discovering =
                    reply.value().variant().toBool();
                emit updated();
            }
        }
    );

    refreshDevices();
}

void BluetoothManager::refreshDevices()
{
    if (adapterPath.isEmpty())
        return;

    QDBusInterface manager(
        BLUEZ_SERVICE,
        "/",
        OBJECT_MANAGER_INTERFACE,
        bus
    );

    QDBusPendingCall pending =
        manager.asyncCall("GetManagedObjects");
    QDBusPendingCallWatcher *watcher =
        new QDBusPendingCallWatcher(pending, this);

    connect(
        watcher,
        &QDBusPendingCallWatcher::finished,
        this,
        [this, watcher]() {
            QDBusPendingReply<BluezManagedObjects> reply(*watcher);
            watcher->deleteLater();

            if (reply.isError()) {
                m_lastError =
                    "Bluetooth device listing failed.";
                emit errorOccurred(m_lastError);
                return;
            }

            QVariantList newDevices;
            const BluezManagedObjects objects = reply.value();

            for (auto it = objects.cbegin();
                 it != objects.cend();
                 ++it) {
                const BluezInterfaces &interfaces = it.value();
                if (!interfaces.contains(DEVICE_INTERFACE))
                    continue;

                const QVariantMap properties =
                    interfaces.value(DEVICE_INTERFACE);

                const QString deviceAdapterPath =
                    properties.value("Adapter")
                        .value<QDBusObjectPath>()
                        .path();
                if (deviceAdapterPath != adapterPath) {
                    continue;
                }

                QVariantMap device;
                device["name"] =
                    properties.value("Name").toString();
                device["paired"] =
                    properties.value("Paired").toBool();
                device["trusted"] =
                    properties.value("Trusted").toBool();
                device["connected"] =
                    properties.value("Connected").toBool();
                device["path"] = it.key().path();

                if (properties.contains("RSSI")) {
                    device["rssi"] =
                        properties.value("RSSI").toInt();
                    device["signalAvailable"] = true;
                } else {
                    device["rssi"] = 0;
                    device["signalAvailable"] = false;
                }

                newDevices.append(device);
            }

            m_devices = newDevices;
            emit updated();
        }
    );
}

void BluetoothManager::setBluetoothEnabled(bool enabled)
{
    if (!m_adapterAvailable || m_busy)
        return;

    QDBusInterface adapter(
        BLUEZ_SERVICE,
        adapterPath,
        PROPERTIES_INTERFACE,
        bus
    );

    QDBusPendingCall pending = adapter.asyncCall(
        "Set",
        ADAPTER_INTERFACE,
        "Powered",
        QVariant::fromValue(QDBusVariant(enabled))
    );
    startOperation(pending, enabled
        ? "Enabling Bluetooth"
        : "Disabling Bluetooth", {}, adapterPath);
}

void BluetoothManager::startDiscovery()
{
    if (!m_adapterAvailable || m_busy || m_discovering)
        return;

    QDBusInterface adapter(
        BLUEZ_SERVICE,
        adapterPath,
        ADAPTER_INTERFACE,
        bus
    );

    QDBusPendingCall pending =
        adapter.asyncCall("StartDiscovery");
    startOperation(pending, "Starting Bluetooth discovery", {}, adapterPath);
}

void BluetoothManager::stopDiscovery()
{
    if (!m_adapterAvailable || m_busy || !m_discovering)
        return;

    QDBusInterface adapter(
        BLUEZ_SERVICE,
        adapterPath,
        ADAPTER_INTERFACE,
        bus
    );

    QDBusPendingCall pending =
        adapter.asyncCall("StopDiscovery");
    startOperation(pending, "Stopping Bluetooth discovery", {}, adapterPath);
}

void BluetoothManager::startOperation(
    const QDBusPendingCall &pending,
    const QString &operationName,
    const QString &devicePath,
    const QString &operationAdapterPath
)
{
    auto *operation = new PendingOperation;
    operation->id = m_nextOperationId++;
    operation->operationName = operationName;
    operation->devicePath = devicePath;
    operation->adapterPath = operationAdapterPath;
    operation->watcher = new QDBusPendingCallWatcher(pending, this);
    operation->timeout = new QTimer(this);
    operation->timeout->setSingleShot(true);
    operation->timeout->setInterval(15000);

    const quint64 operationId = operation->id;
    m_pendingOperations.insert(operationId, operation);
    if (!devicePath.isEmpty())
        m_busyDevicePaths.insert(devicePath);
    m_busy = std::any_of(
        m_pendingOperations.cbegin(),
        m_pendingOperations.cend(),
        [](const PendingOperation *pendingOperation) {
            return pendingOperation->devicePath.isEmpty();
        }
    );

    m_lastError.clear();
    connect(
        operation->timeout,
        &QTimer::timeout,
        this,
        [this, operationId, operationName]() {
            finishOperation(
                operationId,
                operationName + " timed out."
            );
        }
    );
    connect(
        operation->watcher,
        &QDBusPendingCallWatcher::finished,
        this,
        [this, operationId, watcher = operation->watcher.data()]() {
            QDBusPendingReply<> reply(*watcher);
            finishOperation(
                operationId,
                reply.isError() ? reply.error().message() : QString()
            );
        }
    );
    operation->timeout->start();
    emit updated();
}

void BluetoothManager::finishOperation(
    quint64 operationId,
    const QString &errorMessage
)
{
    auto it = m_pendingOperations.find(operationId);
    if (it == m_pendingOperations.end())
        return;

    PendingOperation *operation = it.value();
    m_pendingOperations.erase(it);

    if (operation->timeout) {
        operation->timeout->stop();
        operation->timeout->deleteLater();
    }

    if (operation->watcher) {
        QObject::disconnect(operation->watcher, nullptr, this, nullptr);
        operation->watcher->deleteLater();
    }

    if (!operation->devicePath.isEmpty())
        m_busyDevicePaths.remove(operation->devicePath);
    delete operation;

    m_busy = std::any_of(
        m_pendingOperations.cbegin(),
        m_pendingOperations.cend(),
        [](const PendingOperation *pendingOperation) {
            return pendingOperation->devicePath.isEmpty();
        }
    );

    if (!errorMessage.isEmpty()) {
        m_lastError = errorMessage;
        emit errorOccurred(m_lastError);
    }

    emit updated();
    refresh();
}

void BluetoothManager::cancelOperationsForPath(
    const QString &path,
    const QString &errorMessage,
    bool adapterPath
)
{
    QList<quint64> operationIds;
    for (auto it = m_pendingOperations.cbegin();
         it != m_pendingOperations.cend();
         ++it) {
        const PendingOperation *operation = it.value();
        const QString operationPath = adapterPath
            ? operation->adapterPath
            : operation->devicePath;
        if (operationPath == path)
            operationIds.append(it.key());
    }

    for (quint64 operationId : operationIds)
        finishOperation(operationId, errorMessage);
}

void BluetoothManager::propertiesChanged(
    const QString &interfaceName,
    const QVariantMap &changedProperties,
    const QStringList &invalidatedProperties
)
{
    Q_UNUSED(interfaceName);
    Q_UNUSED(changedProperties);
    Q_UNUSED(invalidatedProperties);

    discoverAdapter();
}

void BluetoothManager::interfacesAdded(
    const QDBusObjectPath &objectPath,
    const BluezInterfaces &interfaces
)
{
    Q_UNUSED(objectPath);
    Q_UNUSED(interfaces);
    discoverAdapter();
}

void BluetoothManager::interfacesRemoved(
    const QDBusObjectPath &objectPath,
    const QStringList &interfaces
)
{
    if (interfaces.contains(ADAPTER_INTERFACE)) {
        cancelOperationsForPath(
            objectPath.path(),
            "Bluetooth adapter was removed.",
            true
        );
    }

    if (interfaces.contains(DEVICE_INTERFACE)) {
        cancelOperationsForPath(
            objectPath.path(),
            "Bluetooth device was removed.",
            false
        );
    }

    discoverAdapter();
}
void BluetoothManager::pairDevice(const QString &devicePath)
{
    if (!m_adapterAvailable
        || m_busyDevicePaths.contains(devicePath))
        return;

    QDBusInterface device(
        BLUEZ_SERVICE,
        devicePath,
        DEVICE_INTERFACE,
        bus
    );

    if (!device.isValid()) {
        m_busyDevicePaths.remove(devicePath);
        m_lastError = "Device is no longer available.";
        emit errorOccurred(m_lastError);
        emit updated();
        return;
    }

    QDBusPendingCall pending =
        device.asyncCall("Pair");
    startOperation(pending, "Pairing with device", devicePath, adapterPath);
}

void BluetoothManager::connectDevice(const QString &devicePath)
{
    if (!m_adapterAvailable
        || m_busyDevicePaths.contains(devicePath))
        return;

    QDBusInterface device(
        BLUEZ_SERVICE,
        devicePath,
        DEVICE_INTERFACE,
        bus
    );

    if (!device.isValid()) {
        m_busyDevicePaths.remove(devicePath);
        m_lastError = "Device is no longer available.";
        emit errorOccurred(m_lastError);
        emit updated();
        return;
    }

    QDBusPendingCall pending =
        device.asyncCall("Connect");
    startOperation(pending, "Connecting to device", devicePath, adapterPath);
}

void BluetoothManager::disconnectDevice(const QString &devicePath)
{
    if (!m_adapterAvailable
        || m_busyDevicePaths.contains(devicePath))
        return;

    QDBusInterface device(
        BLUEZ_SERVICE,
        devicePath,
        DEVICE_INTERFACE,
        bus
    );

    if (!device.isValid()) {
        m_busyDevicePaths.remove(devicePath);
        m_lastError = "Device is no longer available.";
        emit errorOccurred(m_lastError);
        emit updated();
        return;
    }

    QDBusPendingCall pending =
        device.asyncCall("Disconnect");
    startOperation(pending, "Disconnecting from device", devicePath, adapterPath);
}

void BluetoothManager::forgetDevice(const QString &devicePath)
{
    if (!m_adapterAvailable
        || m_busyDevicePaths.contains(devicePath))
        return;

    QDBusInterface adapter(
        BLUEZ_SERVICE,
        adapterPath,
        ADAPTER_INTERFACE,
        bus
    );

    QDBusPendingCall pending = adapter.asyncCall(
        "RemoveDevice",
        QVariant::fromValue(QDBusObjectPath(devicePath))
    );
    startOperation(pending, "Forgetting device", devicePath, adapterPath);
}
