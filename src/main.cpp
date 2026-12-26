#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QCoreApplication>

#include "AppLauncher.h"
#include "SystemMonitor.h"
#include "IconImageProvider.h"
#include "PackageInstaller.h"
#include "WifiManager.h"
#include "BluetoothManager.h"

int main(int argc, char *argv[])
{
    QGuiApplication app(argc, argv);

    AppLauncher appLauncher;
    SystemMonitor systemMonitor(&app);
    PackageInstaller packageInstaller;
    WifiManager wifiManager(&app);
    BluetoothManager bluetoothManager(&app);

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

    engine.loadFromModule("Celestial", "Main");

    if (engine.rootObjects().isEmpty())
        return -1;

    return app.exec();
}
