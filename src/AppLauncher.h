
#pragma once

#include <QObject>
#include <QString>

class AppLauncher : public QObject
{
    Q_OBJECT

public:
    explicit AppLauncher(QObject *parent = nullptr);

    Q_INVOKABLE bool launch(const QString &appName);
    Q_INVOKABLE bool lockScreen();
    Q_INVOKABLE bool launchRayeStore();
    Q_INVOKABLE bool launchRayeStoreAppstream();
};
