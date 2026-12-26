#pragma once

#include <QObject>
#include <QString>
#include <QVariantList>
#include <QTimer>
#include <QDBusConnection>

class BluetoothManager : public QObject
{
    Q_OBJECT

    Q_PROPERTY(bool bluetoothEnabled READ bluetoothEnabled NOTIFY updated)
    Q_PROPERTY(bool discovering READ discovering NOTIFY updated)
    Q_PROPERTY(QVariantList devices READ devices NOTIFY updated)

public:
    explicit BluetoothManager(QObject *parent = nullptr);

    bool bluetoothEnabled() const;
    bool discovering() const;
    QVariantList devices() const;

    Q_INVOKABLE void refresh();
    Q_INVOKABLE void setBluetoothEnabled(bool enabled);
    Q_INVOKABLE void startDiscovery();
    Q_INVOKABLE void stopDiscovery();
    Q_INVOKABLE void pairDevice(const QString &devicePath);
    Q_INVOKABLE void connectDevice(const QString &devicePath);
    Q_INVOKABLE void disconnectDevice(const QString &devicePath);
    Q_INVOKABLE void forgetDevice(const QString &devicePath);

signals:
    void updated();
    void errorOccurred(const QString &message);

private slots:
    void propertiesChanged(
        const QString &interfaceName,
        const QVariantMap &changedProperties,
        const QStringList &invalidatedProperties
    );

private:
    void refreshDevices();

    QDBusConnection bus = QDBusConnection::systemBus();
    QTimer refreshTimer;

    QString adapterPath = "/org/bluez/hci0";

    bool m_bluetoothEnabled = false;
    bool m_discovering = false;
    QVariantList m_devices;
};
