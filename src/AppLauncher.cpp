
#include "AppLauncher.h"

#include <QProcess>
#include <QHash>
#include <QDir>
#include <QDBusInterface>
#include <QDBusReply>
#include <QDebug>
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
    qInfo() << "[Celestial] Launching Raye Store: /usr/bin/raye-store";

    const bool launched = QProcess::startDetached(
        "/usr/bin/raye-store",
        {}
    );

    if (!launched)
        qWarning() << "[Celestial] Failed to launch Raye Store";

    return launched;
}

bool AppLauncher::launchRayeStoreAppstream()
{
    qInfo() << "[Celestial] Launching Raye Store with AppStream URI:"
            << "appstream://org.raye.store";

    const bool launched = QProcess::startDetached(
        "/usr/bin/raye-store",
        { "appstream://org.raye.store" }
    );

    if (!launched)
        qWarning() << "[Celestial] Failed to launch Raye Store AppStream URI";

    return launched;
}
