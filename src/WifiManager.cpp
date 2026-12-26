#include "WifiManager.h"

#include <QDebug>
#include <QVariantMap>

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
qDebug() << "Wi-Fi enabled:" << m_wifiEnabled;
qDebug() << "Connected network:" << m_connectedNetwork;
qDebug() << "Available networks:" << m_availableNetworks;

    emit updated();
}
void WifiManager::connectToNetwork(
    const QString &ssid,
    const QString &password)
{
    if (!client) {
        emit errorOccurred("NetworkManager is unavailable.");
        return;
    }

    if (ssid.isEmpty()) {
        emit errorOccurred("Network name cannot be empty.");
        return;
    }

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

                emit self->errorOccurred(message);

                if (error)
                    g_error_free(error);
            } else {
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
    if (!client) {
        emit errorOccurred("NetworkManager is unavailable.");
        return;
    }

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
                    emit self->errorOccurred(
                        error ? QString::fromUtf8(error->message)
                              : QString("Could not disconnect Wi-Fi."));
                }

                if (error)
                    g_error_free(error);

                self->refresh();
            },
            this
        );

        return;
    }

    emit errorOccurred("No active Wi-Fi connection was found.");
}
