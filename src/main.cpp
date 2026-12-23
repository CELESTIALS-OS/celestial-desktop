#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QCoreApplication>

#include "AppLauncher.h"
#include "SystemMonitor.h"
#include "IconImageProvider.h"

int main(int argc, char *argv[])
{
    QGuiApplication app(argc, argv);

    AppLauncher appLauncher;
    SystemMonitor systemMonitor(&app);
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
        "systemMonitor",
        &systemMonitor
    );

    engine.loadFromModule("Celestial", "Main");

    if (engine.rootObjects().isEmpty())
        return -1;

    return app.exec();
}
