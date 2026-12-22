#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QCoreApplication>

#include "AppLauncher.h"

int main(int argc, char *argv[])
{
    QGuiApplication app(argc, argv);

    AppLauncher appLauncher;
    QQmlApplicationEngine engine;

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

    engine.loadFromModule("Celestial", "Main");

    if (engine.rootObjects().isEmpty())
        return -1;

    return app.exec();
}