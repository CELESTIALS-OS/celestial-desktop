
#include "AppLauncher.h"

#include <QProcess>
#include <QHash>
#include <QDir>
#include <QDBusInterface>
#include <QDBusReply>
AppLauncher::AppLauncher(QObject *parent)
    : QObject(parent)
{
}

bool AppLauncher::launch(const QString &appName)
{
    if (appName == "Browser") {
        return QProcess::startDetached("google-chrome", {});
    }

    static const QHash<QString, QString> applications = {
        { "Terminal", "konsole" },
        { "Files", "dolphin" },
        { "Settings", "systemsettings" },
        { "Firefox", "firefox" },
        { "Google Chrome", "google-chrome" }
    };

    const auto it = applications.constFind(appName);

    if (it == applications.cend())
        return false;

    if (appName == "Files") {
        return QProcess::startDetached(
            it.value(),
            { QDir::homePath() }
        );
    }

    return QProcess::startDetached(it.value(), {});
}

bool AppLauncher::lockScreen()
{
    QDBusInterface screenSaver(
        "org.freedesktop.ScreenSaver",
        "/ScreenSaver",
        "org.freedesktop.ScreenSaver",
        QDBusConnection::sessionBus()
    );

    if (screenSaver.isValid()) {
        QDBusReply<void> reply = screenSaver.call("Lock");

        if (reply.isValid())
            return true;
    }

    return QProcess::startDetached("xdg-screensaver", { "lock" });
}

bool AppLauncher::launchRayeStore()
{
    return QProcess::startDetached(
        "/usr/bin/raye-store",
        {}
    );
}
