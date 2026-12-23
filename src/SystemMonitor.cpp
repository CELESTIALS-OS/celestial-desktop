#include "SystemMonitor.h"

#include <QDebug>
#include <QDir>
#include <QFile>
#include <QMap>
#include <QRegularExpression>
#include <QStorageInfo>
#include <QTextStream>
#include <QVariantMap>
#include <algorithm>

#include <unistd.h>

namespace {

bool readUnsignedFile(const QString &path, quint64 &value)
{
    QFile file(path);

    if (!file.open(QIODevice::ReadOnly | QIODevice::Text))
        return false;

    bool ok = false;
    value = QString::fromLatin1(file.readAll()).trimmed().toULongLong(&ok);

    return ok;
}

QString readTextFile(const QString &path)
{
    QFile file(path);

    if (!file.open(QIODevice::ReadOnly | QIODevice::Text))
        return {};

    return QString::fromLocal8Bit(file.readAll()).trimmed();
}

QString formatDeviceName(const QString &pciId)
{
    const QString vendor = pciId.section(':', 0, 0).toLower();
    const QString device = pciId.section(':', 1, 1).toLower();

    if (vendor == "8086" && device == "1616")
        return "Intel HD Graphics 5500";

    if (vendor == "8086")
        return "Intel Graphics (" + pciId + ")";

    if (vendor == "10de")
        return "NVIDIA Graphics (" + pciId + ")";

    if (vendor == "1002")
        return "AMD Graphics (" + pciId + ")";

    return pciId.isEmpty() ? "Graphics device" : "GPU " + pciId;
}

} // namespace

SystemMonitor::SystemMonitor(QObject *parent)
    : QObject(parent)
{
    const long ticks = ::sysconf(_SC_CLK_TCK);
    const long pageSize = ::sysconf(_SC_PAGESIZE);

    if (ticks > 0)
        clockTicks_ = ticks;

    if (pageSize > 0)
        pageSize_ = pageSize;

    elapsedTimer_.start();

    updateCpuInfo();
    updateGpu();
    refresh();

    timer_.setInterval(1000);

    connect(&timer_, &QTimer::timeout,
            this, &SystemMonitor::refresh);

    timer_.start();
}

double SystemMonitor::cpuUsage() const { return cpuUsage_; }
QString SystemMonitor::cpuModel() const { return cpuModel_; }
int SystemMonitor::cpuLogicalCores() const { return cpuLogicalCores_; }
double SystemMonitor::cpuFrequencyMHz() const { return cpuFrequencyMHz_; }

qulonglong SystemMonitor::memoryTotalBytes() const { return memoryTotalBytes_; }
qulonglong SystemMonitor::memoryUsedBytes() const { return memoryUsedBytes_; }
qulonglong SystemMonitor::swapTotalBytes() const { return swapTotalBytes_; }
qulonglong SystemMonitor::swapUsedBytes() const { return swapUsedBytes_; }

QVariantList SystemMonitor::processes() const { return processes_; }
int SystemMonitor::processCount() const { return processCount_; }
QVariantList SystemMonitor::applications() const { return applications_; }

QString SystemMonitor::gpuName() const { return gpuName_; }
QString SystemMonitor::gpuDriver() const { return gpuDriver_; }
int SystemMonitor::gpuFrequencyMHz() const { return gpuFrequencyMHz_; }
int SystemMonitor::gpuMaxFrequencyMHz() const { return gpuMaxFrequencyMHz_; }

bool SystemMonitor::gpuUtilizationAvailable() const
{
    return gpuUtilizationAvailable_;
}

QString SystemMonitor::gpuUtilizationText() const
{
    return gpuUtilizationText_;
}

QVariantList SystemMonitor::storageVolumes() const
{
    return storageVolumes_;
}

double SystemMonitor::networkDownloadBytesPerSecond() const
{
    return networkDownloadBytesPerSecond_;
}

double SystemMonitor::networkUploadBytesPerSecond() const
{
    return networkUploadBytesPerSecond_;
}

bool SystemMonitor::readCpuCounters(quint64 &total, quint64 &idle) const
{
    QFile file("/proc/stat");

    if (!file.open(QIODevice::ReadOnly | QIODevice::Text))
        return false;

    const QString line = QString::fromLatin1(file.readLine()).simplified();
    const QStringList fields = line.split(' ', Qt::SkipEmptyParts);

    if (fields.size() < 5 || fields.first() != "cpu")
        return false;

    total = 0;
    idle = 0;

    for (int i = 1; i < fields.size(); ++i) {
        bool ok = false;
        const quint64 value = fields.at(i).toULongLong(&ok);

        if (ok)
            total += value;

        if (i == 4 || i == 5) {
            if (ok)
                idle += value;
        }
    }

    return true;
}

void SystemMonitor::updateCpuInfo()
{
    const QString cpuInfo = readTextFile("/proc/cpuinfo");

    if (cpuModel_.isEmpty()) {
        const QStringList lines = cpuInfo.split('\n');

        for (const QString &line : lines) {
            if (line.startsWith("model name")) {
                cpuModel_ = line.section(':', 1).trimmed();
                break;
            }
        }

        if (cpuModel_.isEmpty())
            cpuModel_ = "Unknown processor";
    }

    if (cpuLogicalCores_ == 0) {
        QDir cpuDirectory("/sys/devices/system/cpu");

        const QStringList entries = cpuDirectory.entryList(
            QDir::Dirs | QDir::NoDotAndDotDot
        );

        const QRegularExpression expression("^cpu[0-9]+$");

        for (const QString &entry : entries) {
            if (expression.match(entry).hasMatch())
                ++cpuLogicalCores_;
        }
    }

    quint64 frequency = 0;

    if (readUnsignedFile(
            "/sys/devices/system/cpu/cpu0/cpufreq/scaling_cur_freq",
            frequency
        ) || readUnsignedFile(
            "/sys/devices/system/cpu/cpu0/cpufreq/cpuinfo_cur_freq",
            frequency
        )) {
        cpuFrequencyMHz_ = static_cast<double>(frequency) / 1000.0;
    }
}

void SystemMonitor::updateMemory()
{
    QFile file("/proc/meminfo");

    if (!file.open(QIODevice::ReadOnly | QIODevice::Text)) {
        qWarning() << "[Celestial Memory] Cannot open /proc/meminfo:"
                   << file.errorString();
        return;
    }

    QMap<QString, quint64> values;

    const QList<QByteArray> lines = file.readAll().split('\n');

    for (const QByteArray &line : lines) {
        const qsizetype separator = line.indexOf(':');

        if (separator < 0)
            continue;

        const QString key =
            QString::fromLatin1(line.left(separator).trimmed());

        const QByteArray valueText =
            line.mid(separator + 1).simplified().split(' ').value(0);

        bool ok = false;
        const quint64 value = valueText.toULongLong(&ok);

        if (ok)
            values.insert(key, value * 1024ULL);
    }

    memoryTotalBytes_ = values.value("MemTotal");

    const qulonglong available = values.value("MemAvailable");

    memoryUsedBytes_ = memoryTotalBytes_ > available
        ? memoryTotalBytes_ - available : 0;

    swapTotalBytes_ = values.value("SwapTotal");

    const qulonglong swapFree = values.value("SwapFree");

    swapUsedBytes_ = swapTotalBytes_ > swapFree
        ? swapTotalBytes_ - swapFree : 0;

    if (memoryTotalBytes_ == 0) {
        qWarning() << "[Celestial Memory] Failed to parse memory totals."
                   << "Parsed keys:" << values.keys();
    }

    static bool diagnosticPrinted = false;

    if (!diagnosticPrinted) {
        qInfo().noquote()
            << "[Celestial Memory]"
            << "Total:" << memoryTotalBytes_
            << "Used:" << memoryUsedBytes_
            << "Swap:" << swapUsedBytes_;

        diagnosticPrinted = true;
    }
}
void SystemMonitor::updateProcesses(double elapsedSeconds)
{
    QDir procDirectory("/proc");

    const QStringList entries = procDirectory.entryList(
        QDir::Dirs | QDir::NoDotAndDotDot
    );

    QHash<qint64, ProcessSample> currentSamples;
    QVariantList nextProcesses;
    QMap<QString, QVariantMap> applicationGroups;

    for (const QString &entry : entries) {
        bool pidOk = false;
        const qint64 pid = entry.toLongLong(&pidOk);

        if (!pidOk || pid <= 0)
            continue;

        QFile statFile("/proc/" + entry + "/stat");

        if (!statFile.open(QIODevice::ReadOnly | QIODevice::Text))
            continue;

        const QString stat = QString::fromLocal8Bit(statFile.readAll()).trimmed();

        const int leftParen = stat.indexOf('(');
        const int rightParen = stat.lastIndexOf(')');

        if (leftParen < 0 || rightParen <= leftParen)
            continue;

        const QString name = stat.mid(
            leftParen + 1,
            rightParen - leftParen - 1
        );

        const QStringList fields = stat.mid(rightParen + 1)
                                       .simplified()
                                       .split(' ', Qt::SkipEmptyParts);

        if (fields.size() <= 21)
            continue;

        bool utimeOk = false;
        bool stimeOk = false;
        bool startOk = false;
        bool rssOk = false;

        const quint64 utime = fields.at(11).toULongLong(&utimeOk);
        const quint64 stime = fields.at(12).toULongLong(&stimeOk);
        const quint64 startTime = fields.at(19).toULongLong(&startOk);
        const qint64 rssPages = fields.at(21).toLongLong(&rssOk);

        if (!utimeOk || !stimeOk || !startOk)
            continue;

        const quint64 totalTicks = utime + stime;

        currentSamples.insert(pid, { totalTicks, startTime });

        double cpuPercent = 0.0;

        const auto previous = previousProcesses_.constFind(pid);

        if (previous != previousProcesses_.cend()
            && previous->startTime == startTime
            && elapsedSeconds > 0.0
            && totalTicks >= previous->totalTicks) {

            const quint64 deltaTicks = totalTicks - previous->totalTicks;

            cpuPercent = (static_cast<double>(deltaTicks) * 100.0)
                         / (static_cast<double>(clockTicks_) * elapsedSeconds);
        }

        const qulonglong memoryBytes =
            rssOk && rssPages > 0
                ? static_cast<qulonglong>(rssPages) * static_cast<qulonglong>(pageSize_)
                : 0;

        const QString lowerName = name.toLower();
        QString applicationName;
        QString iconName;

        if (lowerName.startsWith("chrome")) {
            applicationName = "Google Chrome";
            iconName = "google-chrome";
        } else if (lowerName.startsWith("firefox")) {
            applicationName = "Firefox";
            iconName = "firefox";
        } else if (lowerName == "code" || lowerName == "code-insiders") {
            applicationName = "Visual Studio Code";
            iconName = "visual-studio-code";
        } else if (lowerName == "dolphin") {
            applicationName = "Dolphin";
            iconName = "system-file-manager";
        } else if (lowerName == "konsole") {
            applicationName = "Konsole";
            iconName = "utilities-terminal";
        } else if (lowerName.startsWith("systemsettings")) {
            applicationName = "System Settings";
            iconName = "preferences-system";
        } else if (lowerName == "celestial-desktop") {
            applicationName = "Celestial Desktop";
            iconName = "computer";
        } else if (lowerName.startsWith("raye-community")) {
            applicationName = "Raye Community";
            iconName = "applications-internet";
        }

        if (!applicationName.isEmpty()) {
            QVariantMap group = applicationGroups.value(applicationName);

            group.insert("name", applicationName);
            group.insert("iconName", iconName);
            group.insert("processCount",
                         group.value("processCount").toInt() + 1);
            group.insert("cpuPercent",
                         group.value("cpuPercent").toDouble() + cpuPercent);
            group.insert("memoryBytes",
                         group.value("memoryBytes").toULongLong() + memoryBytes);

            applicationGroups.insert(applicationName, group);
        }

        QVariantMap process;
        process.insert("pid", pid);
        process.insert("name", name);
        process.insert("cpuPercent", cpuPercent);
        process.insert("memoryBytes", memoryBytes);
        process.insert("memoryMB",
                       static_cast<double>(memoryBytes) / (1024.0 * 1024.0));

        nextProcesses.append(process);
    }

    processCount_ = nextProcesses.size();
    previousProcesses_ = currentSamples;

    QVariantList nextApplications;

    for (QVariantMap group : applicationGroups) {
        const qulonglong memory =
            group.value("memoryBytes").toULongLong();

        group.insert("memoryMB",
                     static_cast<double>(memory) / (1024.0 * 1024.0));

        nextApplications.append(group);
    }

    std::sort(nextApplications.begin(), nextApplications.end(),
              [](const QVariant &left, const QVariant &right) {
        return left.toMap().value("cpuPercent").toDouble()
             > right.toMap().value("cpuPercent").toDouble();
    });

    applications_ = nextApplications;

    std::sort(nextProcesses.begin(), nextProcesses.end(),
              [](const QVariant &left, const QVariant &right) {
        const QVariantMap a = left.toMap();
        const QVariantMap b = right.toMap();

        const double cpuA = a.value("cpuPercent").toDouble();
        const double cpuB = b.value("cpuPercent").toDouble();

        if (qAbs(cpuA - cpuB) > 0.001)
            return cpuA > cpuB;

        return a.value("memoryBytes").toULongLong()
             > b.value("memoryBytes").toULongLong();
    });

    if (nextProcesses.size() > 100)
        nextProcesses = nextProcesses.mid(0, 100);

    processes_ = nextProcesses;
}

void SystemMonitor::updateStorage()
{
    QMap<QString, QVariantMap> grouped;

    const QList<QStorageInfo> volumes = QStorageInfo::mountedVolumes();

    for (const QStorageInfo &volume : volumes) {
        if (!volume.isValid() || !volume.isReady() || volume.bytesTotal() <= 0)
            continue;

        const QString device = QString::fromLocal8Bit(volume.device());
        const QString filesystem = QString::fromLocal8Bit(volume.fileSystemType());
        const QString key = device + "|" + filesystem;

        QVariantMap item = grouped.value(key);

        QStringList mountPoints = item.value("mountPoints").toStringList();
        const QString mountPoint = volume.rootPath();

        if (!mountPoints.contains(mountPoint))
            mountPoints.append(mountPoint);

        const qint64 total = volume.bytesTotal();
        const qint64 free = volume.bytesFree();
        const qint64 available = volume.bytesAvailable();

        item.insert("device", device);
        item.insert("filesystem", filesystem);
        item.insert("totalBytes", static_cast<qulonglong>(total));
        item.insert("usedBytes",
                    static_cast<qulonglong>(qMax<qint64>(0, total - free)));
        item.insert("availableBytes",
                    static_cast<qulonglong>(qMax<qint64>(0, available)));
        item.insert("mountPoints", mountPoints);

        grouped.insert(key, item);
    }

    storageVolumes_.clear();

    for (const QVariantMap &item : grouped)
        storageVolumes_.append(item);
}

void SystemMonitor::updateNetwork(double elapsedSeconds)
{
    QDir networkDirectory("/sys/class/net");

    const QStringList interfaces = networkDirectory.entryList(
        QDir::Dirs | QDir::NoDotAndDotDot
    );

    quint64 totalRx = 0;
    quint64 totalTx = 0;

    for (const QString &interface : interfaces) {
        if (interface == "lo"
            || interface.startsWith("virbr")
            || interface.startsWith("docker")
            || interface.startsWith("veth")
            || interface.startsWith("br-")
            || interface.startsWith("tun")
            || interface.startsWith("tap")) {
            continue;
        }

        const QString base = "/sys/class/net/" + interface;

        if (readTextFile(base + "/operstate") != "up")
            continue;

        quint64 rx = 0;
        quint64 tx = 0;

        if (readUnsignedFile(base + "/statistics/rx_bytes", rx)
            && readUnsignedFile(base + "/statistics/tx_bytes", tx)) {
            totalRx += rx;
            totalTx += tx;
        }
    }

    networkDownloadBytesPerSecond_ = 0.0;
    networkUploadBytesPerSecond_ = 0.0;

    if (hasPreviousNetworkSample_ && elapsedSeconds > 0.0) {
        const quint64 received = totalRx >= previousRxBytes_
            ? totalRx - previousRxBytes_ : 0;

        const quint64 transmitted = totalTx >= previousTxBytes_
            ? totalTx - previousTxBytes_ : 0;

        networkDownloadBytesPerSecond_ =
            static_cast<double>(received) / elapsedSeconds;

        networkUploadBytesPerSecond_ =
            static_cast<double>(transmitted) / elapsedSeconds;
    }

    previousRxBytes_ = totalRx;
    previousTxBytes_ = totalTx;
    hasPreviousNetworkSample_ = true;
}

void SystemMonitor::updateGpu()
{
    QDir drmDirectory("/sys/class/drm");

    const QStringList entries = drmDirectory.entryList(
        QDir::Dirs | QDir::NoDotAndDotDot
    );

    const QRegularExpression cardExpression("^card[0-9]+$");

    gpuName_ = "No supported GPU detected";
    gpuDriver_ = "Unknown";
    gpuFrequencyMHz_ = -1;
    gpuMaxFrequencyMHz_ = -1;
    gpuUtilizationAvailable_ = false;
    gpuUtilizationText_ = "Utilization unavailable from this driver";

    for (const QString &card : entries) {
        if (!cardExpression.match(card).hasMatch())
            continue;

        const QString base = "/sys/class/drm/" + card;
        const QString devicePath = base + "/device";

        const QString uevent = readTextFile(devicePath + "/uevent");

        QString pciId;
        QString driver;

        for (const QString &line : uevent.split('\n')) {
            if (line.startsWith("PCI_ID="))
                pciId = line.section('=', 1);

            if (line.startsWith("DRIVER="))
                driver = line.section('=', 1);
        }

        gpuName_ = formatDeviceName(pciId);
        gpuDriver_ = driver.isEmpty() ? "Unknown" : driver;

        quint64 frequency = 0;

        const QStringList currentPaths = {
            base + "/gt_act_freq_mhz",
            devicePath + "/gt_act_freq_mhz",
            base + "/gt_cur_freq_mhz",
            devicePath + "/gt_cur_freq_mhz"
        };

        for (const QString &path : currentPaths) {
            if (readUnsignedFile(path, frequency)) {
                gpuFrequencyMHz_ = static_cast<int>(frequency);
                break;
            }
        }

        quint64 maximum = 0;

        const QStringList maximumPaths = {
            base + "/gt_max_freq_mhz",
            devicePath + "/gt_max_freq_mhz"
        };

        for (const QString &path : maximumPaths) {
            if (readUnsignedFile(path, maximum)) {
                gpuMaxFrequencyMHz_ = static_cast<int>(maximum);
                break;
            }
        }

        break;
    }
}

void SystemMonitor::refresh()
{
    const qint64 now = elapsedTimer_.elapsed();

    const double elapsedSeconds = lastSampleMs_ < 0
        ? 0.0
        : static_cast<double>(now - lastSampleMs_) / 1000.0;

    lastSampleMs_ = now;

    quint64 total = 0;
    quint64 idle = 0;

    if (readCpuCounters(total, idle)) {
        if (previousCpuTotal_ != 0 && total > previousCpuTotal_) {
            const quint64 deltaTotal = total - previousCpuTotal_;
            const quint64 deltaIdle = idle >= previousCpuIdle_
                ? idle - previousCpuIdle_ : 0;

            cpuUsage_ = 100.0 * (
                static_cast<double>(deltaTotal - qMin(deltaTotal, deltaIdle))
                / static_cast<double>(deltaTotal)
            );
        }

        previousCpuTotal_ = total;
        previousCpuIdle_ = idle;
    }

    updateCpuInfo();
    updateMemory();
    updateProcesses(elapsedSeconds);
    updateStorage();
    updateNetwork(elapsedSeconds);
    updateGpu();

    emit updated();
}
