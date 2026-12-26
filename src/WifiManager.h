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
    Q_PROPERTY(QString connectedNetwork READ connectedNetwork NOTIFY updated)
    Q_PROPERTY(QVariantList availableNetworks READ availableNetworks NOTIFY updated)

public:
    explicit WifiManager(QObject *parent = nullptr);
    ~WifiManager();

    bool wifiEnabled() const;
    QString connectedNetwork() const;
    QVariantList availableNetworks() const;

    Q_INVOKABLE void refresh();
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
    QString m_connectedNetwork;
    QVariantList m_availableNetworks;
};
