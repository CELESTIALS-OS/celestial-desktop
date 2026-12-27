#include <QApplication>
#include <QDir>
#include <QStandardPaths>
#include <QtWebEngineQuick/QQuickWebEngineProfile>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QCoreApplication>

#include "AppLauncher.h"
#include "SystemMonitor.h"
#include "IconImageProvider.h"
#include "PackageInstaller.h"
#include "WifiManager.h"
#include "BluetoothManager.h"
#include "FileManager.h"
#include "TerminalManager.h"
#include "BrowserManager.h"
#include "SystemUpdateManager.h"
#include "SecurityScanner.h"
#include "CalendarManager.h"
#include "NotificationManager.h"

int main(int argc, char *argv[])
{
    QApplication app(argc, argv);

    AppLauncher appLauncher;
    SystemMonitor systemMonitor(&app);
    PackageInstaller packageInstaller;
    WifiManager wifiManager(&app);
    BluetoothManager bluetoothManager(&app);
    FileManager fileManager(&app);
    TerminalManager terminalManager(&app);

    const QString browserData =
        QStandardPaths::writableLocation(
            QStandardPaths::AppDataLocation
        ) + "/Browser";
    const QString browserCache =
        QStandardPaths::writableLocation(
            QStandardPaths::CacheLocation
        ) + "/Browser";
    const QString downloadPath =
        QStandardPaths::writableLocation(
            QStandardPaths::DownloadLocation
        );

    QDir().mkpath(browserData);
    QDir().mkpath(browserCache);
    QDir().mkpath(downloadPath);

    QQuickWebEngineProfile browserProfile("CelestialBrowser", &app);
    browserProfile.setPersistentStoragePath(browserData);
    browserProfile.setCachePath(browserCache);
    browserProfile.setHttpCacheType(
        QQuickWebEngineProfile::DiskHttpCache
    );
    browserProfile.setPersistentCookiesPolicy(
        QQuickWebEngineProfile::AllowPersistentCookies
    );
    browserProfile.setPersistentPermissionsPolicy(
        QQuickWebEngineProfile::PersistentPermissionsPolicy::StoreOnDisk
    );
    browserProfile.setDownloadPath(downloadPath);

    BrowserManager browserManager(&app, &browserProfile);
    SystemUpdateManager systemUpdateManager(&app);
    SecurityScanner securityScanner(&app);
    NotificationManager notificationManager(&app);
    CalendarManager calendarManager(&app);
    calendarManager.setNotificationManager(&notificationManager);

    QQmlApplicationEngine engine;
    engine.addImageProvider("icons", new IconImageProvider);

    QObject::connect(
        &engine,
        &QQmlApplicationEngine::objectCreationFailed,
        &app,
        []() {
            QCoreApplication::exit(-1);
        },
        Qt::QueuedConnection
    );

    engine.rootContext()->setContextProperty(
        "appLauncher",
        &appLauncher
    );

    engine.rootContext()->setContextProperty(
        "bluetoothManager",
        &bluetoothManager
    );

    engine.rootContext()->setContextProperty(
        "systemMonitor",
        &systemMonitor
    );

    engine.rootContext()->setContextProperty(
        "packageInstaller",
        &packageInstaller
    );

    engine.rootContext()->setContextProperty(
        "wifiManager",
        &wifiManager
    );
    engine.rootContext()->setContextProperty(
        "fileManager",
        &fileManager
    );
    engine.rootContext()->setContextProperty(
        "terminalManager",
        &terminalManager
    );
    engine.rootContext()->setContextProperty(
        "browserManager",
        &browserManager
    );
    engine.rootContext()->setContextProperty(
        "systemUpdateManager",
        &systemUpdateManager
    );
    engine.rootContext()->setContextProperty(
        "securityScanner",
        &securityScanner
    );
    engine.rootContext()->setContextProperty(
        "calendarManager",
        &calendarManager
    );
    engine.rootContext()->setContextProperty(
        "notificationManager",
        &notificationManager
    );
    engine.rootContext()->setContextProperty(
        "browserProfile",
        &browserProfile
    );

    engine.loadFromModule("Celestial", "Main");

    if (engine.rootObjects().isEmpty())
        return -1;

    return app.exec();
}
