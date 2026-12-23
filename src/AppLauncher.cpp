
#include "AppLauncher.h"

#include <QProcess>
#include <QHash>
#include <QDir>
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
