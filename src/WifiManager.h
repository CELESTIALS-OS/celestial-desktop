#pragma once

#include <QObject>
#include <QString>
#include <QVariantList>
#include <QTimer>

typedef struct _NMClient NMClient;

class WifiManager : public QObject
{
    Q_OBJECT

    Q_PROPERTY(bool wifiEnabled READ wifiEnabled NOTIFY updated)
    Q_PROPERTY(bool wifiBusy READ wifiBusy NOTIFY updated)
    Q_PROPERTY(bool wifiSearching READ wifiSearching NOTIFY updated)
    Q_PROPERTY(bool connecting READ connecting NOTIFY updated)
    Q_PROPERTY(bool disconnecting READ disconnecting NOTIFY updated)
    Q_PROPERTY(QString lastError READ lastError NOTIFY errorOccurred)
    Q_PROPERTY(QString connectedNetwork READ connectedNetwork NOTIFY updated)
    Q_PROPERTY(QVariantList availableNetworks READ availableNetworks NOTIFY updated)

public:
    explicit WifiManager(QObject *parent = nullptr);
    ~WifiManager();

    bool wifiEnabled() const;
    bool wifiBusy() const;
    bool wifiSearching() const;
    bool connecting() const;
    bool disconnecting() const;
    QString lastError() const;
    QString connectedNetwork() const;
    QVariantList availableNetworks() const;

    Q_INVOKABLE void refresh();
    Q_INVOKABLE void setWifiEnabled(bool enabled);
    Q_INVOKABLE void startDiscovery();
    Q_INVOKABLE void disconnectFromNetwork();
    Q_INVOKABLE QVariantList savedNetworks() const;
    Q_INVOKABLE void forgetNetwork(const QString &ssid);
    Q_INVOKABLE void connectToNetwork(
        const QString &ssid,
        const QString &password
);

signals:
    void updated();
    void errorOccurred(const QString &message);

private:
    NMClient *client = nullptr;
    QTimer refreshTimer;
    QTimer glibTimer;

    bool m_wifiEnabled = false;
    bool m_wifiBusy = false;
    bool m_wifiSearching = false;
    bool m_connecting = false;
    bool m_disconnecting = false;
    QString m_lastError;
    QString m_connectedNetwork;
    QVariantList m_availableNetworks;
};
