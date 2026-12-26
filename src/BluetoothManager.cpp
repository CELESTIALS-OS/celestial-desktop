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

static const QString BLUEZ_SERVICE = "org.bluez";
static const QString ADAPTER_INTERFACE = "org.bluez.Adapter1";
static const QString DEVICE_INTERFACE = "org.bluez.Device1";
static const QString PROPERTIES_INTERFACE =
    "org.freedesktop.DBus.Properties";
static const QString OBJECT_MANAGER_INTERFACE =
    "org.freedesktop.DBus.ObjectManager";

BluetoothManager::BluetoothManager(QObject *parent)
    : QObject(parent)
{
    bus.connect(
        BLUEZ_SERVICE,
        adapterPath,
        PROPERTIES_INTERFACE,
        "PropertiesChanged",
        this,
        SLOT(propertiesChanged(QString,QVariantMap,QStringList))
    );

    connect(
        &refreshTimer,
        &QTimer::timeout,
        this,
        &BluetoothManager::refresh
    );

    refreshTimer.start(3000);

    refresh();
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

void BluetoothManager::refresh()
{
    QDBusInterface adapter(
        BLUEZ_SERVICE,
        adapterPath,
        PROPERTIES_INTERFACE,
        bus
    );

    if (!adapter.isValid()) {
        m_bluetoothEnabled = false;
        m_discovering = false;
        m_devices.clear();
        emit updated();
        return;
    }

    QDBusReply<QDBusVariant> powered =
        adapter.call("Get", ADAPTER_INTERFACE, "Powered");

    QDBusReply<QDBusVariant> discovering =
        adapter.call("Get", ADAPTER_INTERFACE, "Discovering");

    if (powered.isValid())
        m_bluetoothEnabled = powered.value().variant().toBool();

    if (discovering.isValid())
        m_discovering = discovering.value().variant().toBool();

    refreshDevices();
    emit updated();
}

void BluetoothManager::refreshDevices()
{
    QDBusInterface manager(
        BLUEZ_SERVICE,
        "/",
        OBJECT_MANAGER_INTERFACE,
        bus
    );

QDBusMessage reply = manager.call("GetManagedObjects");

if (reply.type() == QDBusMessage::ErrorMessage ||
    reply.arguments().isEmpty()) {
    qWarning() << "Bluetooth device listing failed:"
               << reply.errorMessage();
    return;
}

const QDBusArgument arg =
    reply.arguments().first().value<QDBusArgument>();

QVariantList newDevices;

arg.beginMap();

while (!arg.atEnd()) {
    QDBusObjectPath objectPath;
    arg.beginMapEntry();
    arg >> objectPath;

    bool isDevice = false;
    QVariantMap properties;

    arg.beginMap();

    while (!arg.atEnd()) {
        QString interfaceName;
        QVariantMap interfaceProperties;

        arg.beginMapEntry();
        arg >> interfaceName;
        arg >> interfaceProperties;
        arg.endMapEntry();

        if (interfaceName == DEVICE_INTERFACE) {
            isDevice = true;
            properties = interfaceProperties;
        }
    }

    arg.endMap();

    arg.endMapEntry();

    if (!isDevice)
        continue;

    QVariantMap device;

    device["name"] = properties.value("Name").toString();
    device["paired"] = properties.value("Paired").toBool();
    device["trusted"] = properties.value("Trusted").toBool();
    device["connected"] = properties.value("Connected").toBool();
    device["path"] = objectPath.path();

    if (properties.contains("RSSI")) {
        device["rssi"] = properties.value("RSSI").toInt();
        device["signalAvailable"] = true;
    } else {
        device["rssi"] = 0;
        device["signalAvailable"] = false;
    }

    newDevices.append(device);
}

arg.endMap();

m_devices = newDevices;
}

void BluetoothManager::setBluetoothEnabled(bool enabled)
{
    QDBusInterface adapter(
        BLUEZ_SERVICE,
        adapterPath,
        PROPERTIES_INTERFACE,
        bus
    );

    QDBusMessage reply = adapter.call(
        "Set",
        ADAPTER_INTERFACE,
        "Powered",
        QVariant::fromValue(QDBusVariant(enabled))
    );

    if (reply.type() == QDBusMessage::ErrorMessage) {
        emit errorOccurred(reply.errorMessage());
        return;
    }

    refresh();
}

void BluetoothManager::startDiscovery()
{
    QDBusInterface adapter(
        BLUEZ_SERVICE,
        adapterPath,
        ADAPTER_INTERFACE,
        bus
    );

    QDBusMessage reply = adapter.call("StartDiscovery");

    if (reply.type() == QDBusMessage::ErrorMessage) {
        emit errorOccurred(reply.errorMessage());
        return;
    }

    refresh();
}

void BluetoothManager::stopDiscovery()
{
    QDBusInterface adapter(
        BLUEZ_SERVICE,
        adapterPath,
        ADAPTER_INTERFACE,
        bus
    );

    QDBusMessage reply = adapter.call("StopDiscovery");

    if (reply.type() == QDBusMessage::ErrorMessage) {
        emit errorOccurred(reply.errorMessage());
        return;
    }

    refresh();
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

    refresh();
}
void BluetoothManager::pairDevice(const QString &devicePath)
{
    QDBusInterface device(
        BLUEZ_SERVICE,
        devicePath,
        DEVICE_INTERFACE,
        bus
    );

    QDBusMessage reply = device.call("Pair");

    if (reply.type() == QDBusMessage::ErrorMessage) {
        emit errorOccurred(reply.errorMessage());
        return;
    }

    refresh();
}

void BluetoothManager::connectDevice(const QString &devicePath)
{
    QDBusInterface device(
        BLUEZ_SERVICE,
        devicePath,
        DEVICE_INTERFACE,
        bus
    );

    QDBusMessage reply = device.call("Connect");

    if (reply.type() == QDBusMessage::ErrorMessage) {
        emit errorOccurred(reply.errorMessage());
        return;
    }

    refresh();
}

void BluetoothManager::disconnectDevice(const QString &devicePath)
{
    QDBusInterface device(
        BLUEZ_SERVICE,
        devicePath,
        DEVICE_INTERFACE,
        bus
    );

    QDBusMessage reply = device.call("Disconnect");

    if (reply.type() == QDBusMessage::ErrorMessage) {
        emit errorOccurred(reply.errorMessage());
        return;
    }

    refresh();
}

void BluetoothManager::forgetDevice(const QString &devicePath)
{
    QDBusInterface adapter(
        BLUEZ_SERVICE,
        adapterPath,
        ADAPTER_INTERFACE,
        bus
    );

    QDBusMessage reply = adapter.call(
        "RemoveDevice",
        QVariant::fromValue(QDBusObjectPath(devicePath))
    );

    if (reply.type() == QDBusMessage::ErrorMessage) {
        emit errorOccurred(reply.errorMessage());
        return;
    }

    refresh();
}
