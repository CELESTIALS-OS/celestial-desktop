#include "WifiManager.h"

#include <QDebug>
#include <QVariantMap>
#include <algorithm>

#pragma push_macro("signals")
#undef signals
#include <NetworkManager.h>
#include <nm-setting-wireless.h>
#include <nm-setting-wireless-security.h>
#include <nm-connection.h>
#include <nm-active-connection.h>
#include <nm-remote-connection.h>
#pragma pop_macro("signals")

WifiManager::WifiManager(QObject *parent)
    : QObject(parent)
{
    GError *error = nullptr;

    client = nm_client_new(nullptr, &error);

    if (!client) {
        qWarning() << "Could not initialize NetworkManager:"
                   << (error ? error->message : "Unknown error");

        if (error)
            g_error_free(error);

        return;
    }

    refresh();
qDebug() << "Saved Wi-Fi profiles:" << savedNetworks();

    connect(&refreshTimer, &QTimer::timeout,
            this, &WifiManager::refresh);

    refreshTimer.start(5000);
connect(&glibTimer, &QTimer::timeout, this, []() {
    while (g_main_context_iteration(nullptr, FALSE)) {
    }
});

glibTimer.start(10);
}

WifiManager::~WifiManager()
{
    if (client)
        g_object_unref(client);
}

bool WifiManager::wifiEnabled() const
{
    return m_wifiEnabled;
}

bool WifiManager::wifiBusy() const
{
    return m_wifiBusy;
}

bool WifiManager::wifiSearching() const
{
    return m_wifiSearching;
}

bool WifiManager::connecting() const
{
    return m_connecting;
}

bool WifiManager::disconnecting() const
{
    return m_disconnecting;
}

QString WifiManager::lastError() const
{
    return m_lastError;
}

void WifiManager::setWifiEnabled(bool enabled)
{
    if (!client) {
        m_lastError = "NetworkManager is unavailable.";
        emit errorOccurred(m_lastError);
        return;
    }

    if (m_wifiBusy) {
        m_lastError = "A Wi-Fi operation is already in progress.";
        emit errorOccurred(m_lastError);
        return;
    }

    if (enabled == m_wifiEnabled) {
        refresh();
        return;
    }

    m_wifiBusy = true;
    m_wifiSearching = false;
    emit updated();

    nm_client_wireless_set_enabled(
        client,
        enabled
    );

    m_wifiBusy = false;
    m_wifiSearching = false;
    m_lastError.clear();

    refresh();

    if (m_wifiEnabled != enabled) {
        m_lastError = enabled
            ? "Wi-Fi could not be enabled."
            : "Wi-Fi could not be disabled.";
        emit errorOccurred(m_lastError);
    } else if (enabled) {
        startDiscovery();
    }

    emit updated();
}

void WifiManager::startDiscovery()
{
    if (!client || !m_wifiEnabled) {
        m_wifiSearching = false;
        emit updated();
        return;
    }

    m_wifiSearching = true;
    emit updated();

    const GPtrArray *devices = nm_client_get_devices(client);
    for (guint i = 0; devices && i < devices->len; ++i) {
        NMDevice *device =
            NM_DEVICE(g_ptr_array_index(devices, i));

        if (!NM_IS_DEVICE_WIFI(device))
            continue;

        NMDeviceWifi *wifi =
            NM_DEVICE_WIFI(device);

        nm_device_wifi_request_scan_async(
            wifi,
            nullptr,
            [](GObject *source, GAsyncResult *result, gpointer userData) {
                auto *self = static_cast<WifiManager *>(userData);
                GError *error = nullptr;

                const gboolean success =
                    nm_device_wifi_request_scan_finish(
                        NM_DEVICE_WIFI(source),
                        result,
                        &error
                    );

                if (!success) {
                    self->m_lastError =
                        error
                            ? QString::fromUtf8(error->message)
                            : QString("Could not refresh Wi-Fi networks.");
                    emit self->errorOccurred(self->m_lastError);
                }

                if (error)
                    g_error_free(error);

                self->m_wifiSearching = false;
                self->refresh();
            },
            this
        );
    }
}

QString WifiManager::connectedNetwork() const
{
    return m_connectedNetwork;
}

QVariantList WifiManager::availableNetworks() const
{
    return m_availableNetworks;
}

void WifiManager::refresh()
{
    if (!client)
        return;

    m_wifiEnabled = nm_client_wireless_get_enabled(client);

    m_connectedNetwork.clear();
    m_availableNetworks.clear();

    const GPtrArray *devices = nm_client_get_devices(client);

    if (devices) {
        for (guint i = 0; i < devices->len; ++i) {
            auto *device = NM_DEVICE(g_ptr_array_index(devices, i));

            if (!NM_IS_DEVICE_WIFI(device))
                continue;

            auto *wifi = NM_DEVICE_WIFI(device);
            NMAccessPoint *active =
                nm_device_wifi_get_active_access_point(wifi);

            if (active) {
                GBytes *ssidBytes = nm_access_point_get_ssid(active);

                if (ssidBytes) {
                    gsize length = 0;
                    const guint8 *data = static_cast<const guint8 *>(
                        g_bytes_get_data(ssidBytes, &length));

                    char *ssid = nm_utils_ssid_to_utf8(data, length);

                    if (ssid) {
                        m_connectedNetwork = QString::fromUtf8(ssid);
                        g_free(ssid);
                    }
                 }
              }

            const GPtrArray *accessPoints =
                nm_device_wifi_get_access_points(wifi);

            if (!accessPoints)
                continue;

            for (guint j = 0; j < accessPoints->len; ++j) {
                auto *ap = NM_ACCESS_POINT(
                    g_ptr_array_index(accessPoints, j));

                GBytes *ssidBytes =
                    nm_access_point_get_ssid(ap);

                if (!ssidBytes)
                    continue;

                gsize length = 0;
                const char *ssidData = static_cast<const char *>(
                    g_bytes_get_data(ssidBytes, &length));

                QString name = QString::fromUtf8(
                    ssidData, static_cast<qsizetype>(length));

                if (name.isEmpty())
                    continue;

                QVariantMap network;
                network["name"] = name;
                network["strength"] =
                    nm_access_point_get_strength(ap);

                const guint wpaFlags =
                    nm_access_point_get_wpa_flags(ap);
                const guint rsnFlags =
                    nm_access_point_get_rsn_flags(ap);
                const guint flags = wpaFlags | rsnFlags;
                const bool requiresPassword =
                    (flags & NM_802_11_AP_SEC_PAIR_WEP40)
                    || (flags & NM_802_11_AP_SEC_PAIR_WEP104)
                    || (flags & NM_802_11_AP_SEC_GROUP_WEP40)
                    || (flags & NM_802_11_AP_SEC_GROUP_WEP104)
                    || (flags & NM_802_11_AP_SEC_KEY_MGMT_PSK)
                    || (flags & NM_802_11_AP_SEC_KEY_MGMT_802_1X);

                network["requiresPassword"] = requiresPassword;
                network["security"] = requiresPassword
                    ? "Secured" : "Open";
                network["connected"] =
                    m_connectedNetwork == name;

                bool exists = false;

                for (const QVariant &item : m_availableNetworks) {
                    if (item.toMap()["name"].toString() == name) {
                        exists = true;
                        break;
                    }
                }

                if (!exists)
                    m_availableNetworks.append(network);
            }
        }
    }
    std::sort(
        m_availableNetworks.begin(),
        m_availableNetworks.end(),
        [](const QVariant &left, const QVariant &right) {
            const QVariantMap a = left.toMap();
            const QVariantMap b = right.toMap();
            return a.value("strength").toInt()
                 > b.value("strength").toInt();
        }
    );
qDebug() << "Wi-Fi enabled:" << m_wifiEnabled;
qDebug() << "Connected network:" << m_connectedNetwork;
qDebug() << "Available networks:" << m_availableNetworks;

    emit updated();
}
void WifiManager::connectToNetwork(
    const QString &ssid,
    const QString &password)
{
    m_lastError.clear();

    if (!client) {
        m_lastError = "NetworkManager is unavailable.";
        emit errorOccurred(m_lastError);
        return;
    }

    if (ssid.isEmpty()) {
        m_lastError = "Network name cannot be empty.";
        emit errorOccurred(m_lastError);
        return;
    }

    if (m_connecting || m_wifiBusy) {
        m_lastError = "A Wi-Fi operation is already in progress.";
        emit errorOccurred(m_lastError);
        return;
    }

    bool requiresPassword = false;
    for (const QVariant &item : m_availableNetworks) {
        const QVariantMap network = item.toMap();
        if (network.value("name").toString() == ssid) {
            requiresPassword =
                network.value("requiresPassword").toBool();
            break;
        }
    }

    if (requiresPassword && password.isEmpty()) {
        m_lastError =
            "A password is required for this secured network.";
        emit errorOccurred(m_lastError);
        return;
    }

    m_connecting = true;
    m_wifiBusy = true;
    emit updated();

    // Create a new connection profile.
    NMConnection *connection = nm_simple_connection_new();

    // Connection settings.
    NMSettingConnection *s_con =
        NM_SETTING_CONNECTION(nm_setting_connection_new());

    QByteArray ssidText = ssid.toUtf8();

    g_object_set(
        G_OBJECT(s_con),
        NM_SETTING_CONNECTION_ID, ssidText.constData(),
        NM_SETTING_CONNECTION_TYPE, NM_SETTING_WIRELESS_SETTING_NAME,
        nullptr
    );

    nm_connection_add_setting(
        connection,
        NM_SETTING(s_con)
    );

    // Wireless settings.
    NMSettingWireless *s_wifi =
        NM_SETTING_WIRELESS(nm_setting_wireless_new());

    GBytes *ssidBytes = g_bytes_new(
        ssidText.constData(),
        static_cast<gsize>(ssidText.size())
    );

    g_object_set(
        G_OBJECT(s_wifi),
        NM_SETTING_WIRELESS_SSID, ssidBytes,
        NM_SETTING_WIRELESS_MODE, NM_SETTING_WIRELESS_MODE_INFRA,
        nullptr
    );

    g_bytes_unref(ssidBytes);

    nm_connection_add_setting(
        connection,
        NM_SETTING(s_wifi)
    );

    // Add password security when a password was supplied.
    if (!password.isEmpty()) {
        NMSettingWirelessSecurity *s_security =
            NM_SETTING_WIRELESS_SECURITY(
                nm_setting_wireless_security_new()
            );

        QByteArray passwordText = password.toUtf8();

        g_object_set(
            G_OBJECT(s_security),
            NM_SETTING_WIRELESS_SECURITY_KEY_MGMT, "wpa-psk",
            NM_SETTING_WIRELESS_SECURITY_PSK, passwordText.constData(),
            nullptr
        );

        nm_connection_add_setting(
            connection,
            NM_SETTING(s_security)
        );
    }

    // Find a Wi-Fi adapter.
    NMDevice *wifiDevice = nullptr;
    const GPtrArray *devices = nm_client_get_devices(client);

    for (guint i = 0; devices && i < devices->len; ++i) {
        NMDevice *device =
            NM_DEVICE(g_ptr_array_index(devices, i));

        if (NM_IS_DEVICE_WIFI(device)) {
            wifiDevice = device;
            break;
        }
    }

    if (!wifiDevice) {
        g_object_unref(connection);
        emit errorOccurred("No Wi-Fi adapter was found.");
        return;
    }

    // Request asynchronous connection.
    nm_client_add_and_activate_connection2(
        client,
        connection,
        wifiDevice,
        nullptr,
        nullptr,
        nullptr,
        [](GObject *source, GAsyncResult *result, gpointer userData) {
            auto *self = static_cast<WifiManager *>(userData);

            GError *error = nullptr;
            GVariant *outResult = nullptr;

            NMActiveConnection *active =
                nm_client_add_and_activate_connection2_finish(
                    NM_CLIENT(source),
                    result,
                    &outResult,
                    &error
                );

            if (!active) {
                QString message = error
                    ? QString::fromUtf8(error->message)
                    : QString("Could not connect to the Wi-Fi network.");

                self->m_connecting = false;
                self->m_wifiBusy = false;
                self->m_lastError = message;
                emit self->updated();
                emit self->errorOccurred(message);

                if (error)
                    g_error_free(error);
            } else {
                self->m_connecting = false;
                self->m_wifiBusy = false;
                self->m_lastError.clear();
                emit self->updated();
                g_object_unref(active);
                self->refresh();
            }

            if (outResult)
                g_variant_unref(outResult);
        },
        this
    );

    g_object_unref(connection);
}
QVariantList WifiManager::savedNetworks() const
{
    QVariantList networks;

    if (!client)
        return networks;

    const GPtrArray *connections = nm_client_get_connections(client);

    for (guint i = 0; connections && i < connections->len; ++i) {
        auto *remote = NM_REMOTE_CONNECTION(
            g_ptr_array_index(connections, i));

        NMConnection *connection = NM_CONNECTION(remote);
        NMSettingWireless *wireless =
            nm_connection_get_setting_wireless(connection);

        if (!wireless)
            continue;

        GBytes *ssidBytes = nm_setting_wireless_get_ssid(wireless);

        if (!ssidBytes)
            continue;

        gsize length = 0;
        const guint8 *data = static_cast<const guint8 *>(
            g_bytes_get_data(ssidBytes, &length));

        char *ssid = nm_utils_ssid_to_utf8(data, length);

        if (ssid) {
            QString name = QString::fromUtf8(ssid);
            g_free(ssid);

            if (!name.isEmpty() && !networks.contains(name))
                networks.append(name);
        }
    }

    return networks;
}
void WifiManager::forgetNetwork(const QString &ssid)
{
    if (!client || ssid.isEmpty()) {
        emit errorOccurred("Invalid network or NetworkManager unavailable.");
        return;
    }

    const GPtrArray *connections = nm_client_get_connections(client);

    for (guint i = 0; connections && i < connections->len; ++i) {
        auto *remote = NM_REMOTE_CONNECTION(
            g_ptr_array_index(connections, i));

        NMConnection *connection = NM_CONNECTION(remote);
        NMSettingWireless *wireless =
            nm_connection_get_setting_wireless(connection);

        if (!wireless)
            continue;

        GBytes *ssidBytes = nm_setting_wireless_get_ssid(wireless);

        if (!ssidBytes)
            continue;

        gsize length = 0;
        const guint8 *data = static_cast<const guint8 *>(
            g_bytes_get_data(ssidBytes, &length));

        char *name = nm_utils_ssid_to_utf8(data, length);
        if (!name)
            continue;

        QString savedSSID = QString::fromUtf8(name);
        g_free(name);

        if (savedSSID != ssid)
            continue;

        nm_remote_connection_delete_async(
            remote, nullptr,
            [](GObject *source, GAsyncResult *result, gpointer userData) {
                auto *self = static_cast<WifiManager *>(userData);
                GError *error = nullptr;

                gboolean success = nm_remote_connection_delete_finish(
                    NM_REMOTE_CONNECTION(source), result, &error);

                if (!success) {
                    emit self->errorOccurred(
                        error ? QString::fromUtf8(error->message)
                              : QString("Could not forget network."));
                }

                if (error)
                    g_error_free(error);

                self->refresh();
            },
            this
        );

        return;
    }

    emit errorOccurred("Saved network was not found.");
}
void WifiManager::disconnectFromNetwork()
{
    m_lastError.clear();

    if (!client) {
        m_lastError = "NetworkManager is unavailable.";
        emit errorOccurred(m_lastError);
        return;
    }

    if (m_disconnecting || m_wifiBusy) {
        m_lastError = "A Wi-Fi operation is already in progress.";
        emit errorOccurred(m_lastError);
        return;
    }

    m_disconnecting = true;
    m_wifiBusy = true;
    emit updated();

    const GPtrArray *activeConnections =
        nm_client_get_active_connections(client);

    for (guint i = 0;
         activeConnections && i < activeConnections->len;
         ++i) {

        auto *active = NM_ACTIVE_CONNECTION(
            g_ptr_array_index(activeConnections, i));

        const char *type =
            nm_active_connection_get_connection_type(active);

        if (!type || QString::fromUtf8(type) != "802-11-wireless")
            continue;

        nm_client_deactivate_connection_async(
            client,
            active,
            nullptr,
            [](GObject *source, GAsyncResult *result, gpointer userData) {
                auto *self = static_cast<WifiManager *>(userData);
                GError *error = nullptr;

                gboolean success =
                    nm_client_deactivate_connection_finish(
                        NM_CLIENT(source), result, &error);

                if (!success) {
                    self->m_lastError =
                        error ? QString::fromUtf8(error->message)
                              : QString("Could not disconnect Wi-Fi.");
                    emit self->errorOccurred(self->m_lastError);
                }

                if (error)
                    g_error_free(error);

                self->m_disconnecting = false;
                self->m_wifiBusy = false;
                emit self->updated();
                self->refresh();
            },
            this
        );

        return;
    }

    emit errorOccurred("No active Wi-Fi connection was found.");
}
