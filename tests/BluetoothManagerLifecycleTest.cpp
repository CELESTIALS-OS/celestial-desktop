#include <QCoreApplication>
#include <QDBusConnection>
#include <QDBusConnectionInterface>
#include <QDBusContext>
#include <QDBusError>
#include <QDBusInterface>
#include <QDBusMetaType>
#include <QDBusObjectPath>
#include <QDBusVariant>
#include <QElapsedTimer>
#include <QProcess>
#include <QThread>
#include <QTimer>
#include <QSet>
#include <cstdio>
#include <functional>

#define private public
#include "BluetoothManager.h"
#undef private

static const QString adapterPath = QStringLiteral("/org/bluez/hci0");
static const QStringList devicePaths{
    QStringLiteral("/org/bluez/hci0/dev_fast"),
    QStringLiteral("/org/bluez/hci0/dev_slow_a"),
    QStringLiteral("/org/bluez/hci0/dev_slow_b"),
    QStringLiteral("/org/bluez/hci0/dev_error"),
    QStringLiteral("/org/bluez/hci0/dev_remove")};

static BluezManagedObjects makeObjects()
{
    BluezManagedObjects objects;
    objects.insert(
        QDBusObjectPath(adapterPath),
        BluezInterfaces{{"org.bluez.Adapter1",
                         QVariantMap{{"Powered", true}, {"Discovering", false}}}});
    for (qsizetype i = 0; i < devicePaths.size(); ++i) {
        QVariantMap properties{
            {"Name", QString::number(i)},
            {"Adapter", QVariant::fromValue(QDBusObjectPath(adapterPath))},
            {"Paired", true},
            {"Trusted", false},
            {"Connected", false}};
        objects.insert(
            QDBusObjectPath(devicePaths.at(i)),
            BluezInterfaces{{"org.bluez.Device1", properties}});
    }
    return objects;
}

class MockManager final : public QObject, protected QDBusContext
{
    Q_OBJECT
    Q_CLASSINFO("D-Bus Interface", "org.freedesktop.DBus.ObjectManager")
public:
    using QObject::QObject;
    BluezManagedObjects objects = makeObjects();

public slots:
    BluezManagedObjects GetManagedObjects() const { return objects; }

    void RemoveAdapterForTest()
    {
        objects.remove(QDBusObjectPath(adapterPath));
        for (const QString &path : devicePaths)
            objects.remove(QDBusObjectPath(path));
        QDBusMessage signal = QDBusMessage::createSignal(
            "/", "org.freedesktop.DBus.ObjectManager", "InterfacesRemoved");
        signal << QVariant::fromValue(QDBusObjectPath(adapterPath))
               << QVariant::fromValue(QStringList{"org.bluez.Adapter1"});
        connection().send(signal);
    }
};

class MockAdapter final : public QObject
{
    Q_OBJECT
    Q_CLASSINFO("D-Bus Interface", "org.bluez.Adapter1")
    Q_PROPERTY(bool Powered READ powered WRITE setPowered)
    Q_PROPERTY(bool Discovering READ discovering)
public:
    bool powered() const { return true; }
    void setPowered(bool) {}
    bool discovering() const { return false; }

public slots:
    void StartDiscovery() {}
    void StopDiscovery() {}
    void RemoveDevice(const QDBusObjectPath &) {}
};

class MockDevice final : public QObject, protected QDBusContext
{
    Q_OBJECT
    Q_CLASSINFO("D-Bus Interface", "org.bluez.Device1")
public:
    MockDevice(QString path, QObject *parent = nullptr)
        : QObject(parent), m_path(std::move(path)) {}

public slots:
    void Pair() {}
    void Connect() { replyLater(); }
    void Disconnect()
    {
        if (m_path.endsWith("dev_error")) {
            setDelayedReply(true);
            const QDBusConnection bus = connection();
            const QDBusMessage request = message();
            QTimer::singleShot(50, this, [bus, request]() {
                bus.send(request.createErrorReply(
                    QDBusError::Failed, "Mock D-Bus operation failed"));
            });
        } else {
            replyLater();
        }
    }

private:
    void replyLater()
    {
        setDelayedReply(true);
        const QDBusConnection bus = connection();
        const QDBusMessage request = message();
        int delay = 30000;
        if (m_path.endsWith("dev_fast")) delay = 400;
        if (m_path.endsWith("dev_slow_a")) delay = 20000;
        if (m_path.endsWith("dev_slow_b")) delay = 22000;
        QTimer::singleShot(delay, this, [bus, request]() {
            bus.send(request.createReply());
            QDBusMessage signal = QDBusMessage::createSignal(
                "/", "org.example.CelestialBluetoothMock", "ReplySent");
            signal << request.path();
            bus.send(signal);
        });
    }

    QString m_path;
};

class MockSignals final : public QObject
{
    Q_OBJECT
public:
    std::function<void(const QString &)> replyCallback;

public slots:
    void replySent(const QString &path)
    {
        if (replyCallback)
            replyCallback(path);
    }
};

static int runServer(int &argc, char **argv)
{
    QCoreApplication app(argc, argv);
    qDBusRegisterMetaType<BluezInterfaces>();
    qDBusRegisterMetaType<BluezManagedObjects>();
    QDBusConnection bus = QDBusConnection::sessionBus();
    MockManager manager;
    MockAdapter adapter;
    QList<MockDevice *> devices;
    for (const QString &path : devicePaths)
        devices.append(new MockDevice(path, &app));

    if (!bus.registerService("org.bluez")
        || !bus.registerObject("/", &manager, QDBusConnection::ExportAllSlots)
        || !bus.registerObject(adapterPath, &adapter,
                               QDBusConnection::ExportAllSlots
                                   | QDBusConnection::ExportAllProperties))
        return 2;
    for (qsizetype i = 0; i < devicePaths.size(); ++i) {
        if (!bus.registerObject(devicePaths.at(i), devices.at(i),
                                QDBusConnection::ExportAllSlots))
            return 3;
    }
    return app.exec();
}

int main(int argc, char **argv)
{
    if (argc > 1 && QByteArray(argv[1]) == "--server")
        return runServer(argc, argv);

    QCoreApplication app(argc, argv);
    qDBusRegisterMetaType<BluezInterfaces>();
    qDBusRegisterMetaType<BluezManagedObjects>();
    QProcess server;
    server.start(QCoreApplication::applicationFilePath(), {"--server"});
    if (!server.waitForStarted(3000))
        return 10;

    QDBusConnection bus = QDBusConnection::systemBus();
    QElapsedTimer readiness;
    readiness.start();
    while (readiness.elapsed() < 5000) {
        const auto owner = bus.interface()->isServiceRegistered("org.bluez");
        if (owner.isValid() && owner.value())
            break;
        QThread::msleep(10);
    }

    BluetoothManager manager;
    QStringList errors;
    QSet<QObject *> observedChildren;
    QHash<QObject *, int> destructionCounts;
    auto observeChildren = [&]() {
        for (QObject *child : manager.children()) {
            if (child == &manager.refreshTimer
                || (!qobject_cast<QTimer *>(child)
                    && !qobject_cast<QDBusPendingCallWatcher *>(child))
                || observedChildren.contains(child))
                continue;
            observedChildren.insert(child);
            QObject::connect(child, &QObject::destroyed, &app,
                             [&, child]() { ++destructionCounts[child]; });
        }
    };
    QObject::connect(&manager, &BluetoothManager::errorOccurred,
                     &app, [&errors](const QString &error) {
                         errors.append(error);
                     });
    QObject::connect(&manager, &BluetoothManager::updated,
                     &app, observeChildren);
    QObject::connect(&manager, &BluetoothManager::errorOccurred,
                     &app, observeChildren);

    MockSignals mockSignals;
    bus.connect("org.bluez", "/", "org.example.CelestialBluetoothMock",
                "ReplySent", &mockSignals, SLOT(replySent(QString)));

    bool operationsStarted = false;
    bool duplicateCompletionChecked = false;
    bool secondSlowStarted = false;
    bool removalRequested = false;
    bool cleanupScheduled = false;
    quint64 fastOperationId = 0;
    int lateReplies = 0;

    auto fail = [&app, &server](int code, const char *description) {
        std::fprintf(stderr, "FAILED: %s\n", description);
        server.terminate();
        server.waitForFinished(1000);
        app.exit(code);
    };

    auto verifyCleanup = [&]() {
        manager.refreshTimer.stop();
        QTimer::singleShot(300, &app, [&]() {
            for (auto it = destructionCounts.cbegin();
                 it != destructionCounts.cend();
                 ++it) {
                if (it.value() != 1) {
                    fail(19, "watcher/timer not destroyed exactly once");
                    return;
                }
            }
            if (!manager.m_pendingOperations.isEmpty()
                || !manager.m_busyDevicePaths.isEmpty()
                || !manager.findChildren<QDBusPendingCallWatcher *>().isEmpty()) {
                fail(20, "pending operations/watchers remain after cleanup");
                return;
            }
            std::puts("all mock lifecycle checks passed");
            server.terminate();
            server.waitForFinished(1000);
            app.exit(0);
        });
    };

    QObject::connect(&manager, &BluetoothManager::updated, &app, [&]() {
        if (operationsStarted && !duplicateCompletionChecked
            && !manager.deviceBusy(devicePaths.at(0))
            && manager.deviceBusy(devicePaths.at(1))) {
            const qsizetype errorCount = errors.size();
            manager.finishOperation(fastOperationId, "duplicate completion");
            if (errors.size() != errorCount
                || !manager.deviceBusy(devicePaths.at(1))) {
                fail(14, "repeated completion altered unrelated state");
                return;
            }
            duplicateCompletionChecked = true;
        }

        if (removalRequested && !cleanupScheduled
            && !manager.adapterAvailable()
            && !manager.deviceBusy(devicePaths.at(4))
            && errors.size() == 4) {
            cleanupScheduled = true;
            verifyCleanup();
        }
    });

    QObject::connect(&manager, &BluetoothManager::errorOccurred,
                     &app, [&](const QString &error) {
        if (error == "Mock D-Bus operation failed") {
            if (errors.size() != 1
                || manager.deviceBusy(devicePaths.at(3))) {
                fail(12, "failed D-Bus operation cleanup and single error");
                return;
            }
            operationsStarted = true;
            fastOperationId = manager.m_nextOperationId;
            manager.connectDevice(devicePaths.at(0));
            manager.connectDevice(devicePaths.at(1));
            QTimer::singleShot(2000, &app, [&]() {
                manager.connectDevice(devicePaths.at(2));
                secondSlowStarted = true;
            });
            return;
        }

        if (error.endsWith("timed out.") && errors.size() == 2) {
            if (manager.deviceBusy(devicePaths.at(1))
                || !manager.deviceBusy(devicePaths.at(2))
                || !secondSlowStarted) {
                fail(15, "first timeout preserves second pending operation");
            }
            return;
        }

        if (error.endsWith("timed out.") && errors.size() == 3) {
            if (manager.deviceBusy(devicePaths.at(2))) {
                fail(16, "second operation times out independently");
            }
        }
    });

    mockSignals.replyCallback = [&](const QString &path) {
        if (path == devicePaths.at(1) || path == devicePaths.at(2)) {
            ++lateReplies;
            if (lateReplies == 2) {
                if (errors.size() != 3
                    || manager.deviceBusy(devicePaths.at(1))
                    || manager.deviceBusy(devicePaths.at(2))) {
                    fail(17, "late replies do not complete timed-out operations");
                    return;
                }
                manager.connectDevice(devicePaths.at(4));
                QTimer::singleShot(100, &app, [&]() {
                    removalRequested = true;
                    QDBusInterface control(
                        "org.bluez", "/", "org.freedesktop.DBus.ObjectManager", bus);
                    control.asyncCall("RemoveAdapterForTest");
                });
            }
        }
    };

    QTimer::singleShot(500, &app, [&]() {
        if (!manager.adapterAvailable() || manager.devices().size() != 5) {
            fail(11, "mock adapter/device decode");
            return;
        }
        manager.disconnectDevice(devicePaths.at(3));
    });
    return app.exec();
}

#include "BluetoothManagerLifecycleTest.moc"
