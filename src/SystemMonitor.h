#pragma once

#include <QObject>
#include <QHash>
#include <QElapsedTimer>
#include <QTimer>
#include <QVariantList>
#include <QString>

class SystemMonitor : public QObject
{
    Q_OBJECT

    Q_PROPERTY(double cpuUsage READ cpuUsage NOTIFY updated)
    Q_PROPERTY(QString cpuModel READ cpuModel NOTIFY updated)
    Q_PROPERTY(int cpuLogicalCores READ cpuLogicalCores NOTIFY updated)
    Q_PROPERTY(double cpuFrequencyMHz READ cpuFrequencyMHz NOTIFY updated)

    Q_PROPERTY(qulonglong memoryTotalBytes READ memoryTotalBytes NOTIFY updated)
    Q_PROPERTY(qulonglong memoryUsedBytes READ memoryUsedBytes NOTIFY updated)
    Q_PROPERTY(qulonglong swapTotalBytes READ swapTotalBytes NOTIFY updated)
    Q_PROPERTY(qulonglong swapUsedBytes READ swapUsedBytes NOTIFY updated)

    Q_PROPERTY(QVariantList processes READ processes NOTIFY updated)
    Q_PROPERTY(int processCount READ processCount NOTIFY updated)
    Q_PROPERTY(QVariantList applications READ applications NOTIFY updated)

    Q_PROPERTY(QString gpuName READ gpuName NOTIFY updated)
    Q_PROPERTY(QString gpuDriver READ gpuDriver NOTIFY updated)
    Q_PROPERTY(int gpuFrequencyMHz READ gpuFrequencyMHz NOTIFY updated)
    Q_PROPERTY(int gpuMaxFrequencyMHz READ gpuMaxFrequencyMHz NOTIFY updated)
    Q_PROPERTY(bool gpuUtilizationAvailable READ gpuUtilizationAvailable NOTIFY updated)
    Q_PROPERTY(QString gpuUtilizationText READ gpuUtilizationText NOTIFY updated)

    Q_PROPERTY(QVariantList storageVolumes READ storageVolumes NOTIFY updated)

    Q_PROPERTY(double networkDownloadBytesPerSecond READ networkDownloadBytesPerSecond NOTIFY updated)
    Q_PROPERTY(double networkUploadBytesPerSecond READ networkUploadBytesPerSecond NOTIFY updated)

public:
    explicit SystemMonitor(QObject *parent = nullptr);

    double cpuUsage() const;
    QString cpuModel() const;
    int cpuLogicalCores() const;
    double cpuFrequencyMHz() const;

    qulonglong memoryTotalBytes() const;
    qulonglong memoryUsedBytes() const;
    qulonglong swapTotalBytes() const;
    qulonglong swapUsedBytes() const;

    QVariantList processes() const;
    int processCount() const;
    QVariantList applications() const;

    QString gpuName() const;
    QString gpuDriver() const;
    int gpuFrequencyMHz() const;
    int gpuMaxFrequencyMHz() const;
    bool gpuUtilizationAvailable() const;
    QString gpuUtilizationText() const;

    QVariantList storageVolumes() const;

    double networkDownloadBytesPerSecond() const;
    double networkUploadBytesPerSecond() const;

    Q_INVOKABLE void refresh();

signals:
    void updated();

private:
    struct ProcessSample {
        quint64 totalTicks = 0;
        quint64 startTime = 0;
    };

    bool readCpuCounters(quint64 &total, quint64 &idle) const;

    void updateCpuInfo();
    void updateMemory();
    void updateProcesses(double elapsedSeconds);
    void updateStorage();
    void updateNetwork(double elapsedSeconds);
    void updateGpu();

    QTimer timer_;
    QElapsedTimer elapsedTimer_;

    qint64 lastSampleMs_ = -1;
    long clockTicks_ = 100;
    long pageSize_ = 4096;

    quint64 previousCpuTotal_ = 0;
    quint64 previousCpuIdle_ = 0;

    QHash<qint64, ProcessSample> previousProcesses_;

    quint64 previousRxBytes_ = 0;
    quint64 previousTxBytes_ = 0;
    bool hasPreviousNetworkSample_ = false;

    double cpuUsage_ = 0.0;
    QString cpuModel_;
    int cpuLogicalCores_ = 0;
    double cpuFrequencyMHz_ = 0.0;

    qulonglong memoryTotalBytes_ = 0;
    qulonglong memoryUsedBytes_ = 0;
    qulonglong swapTotalBytes_ = 0;
    qulonglong swapUsedBytes_ = 0;

    QVariantList processes_;
    int processCount_ = 0;
    QVariantList applications_;

    QString gpuName_;
    QString gpuDriver_;
    int gpuFrequencyMHz_ = -1;
    int gpuMaxFrequencyMHz_ = -1;
    bool gpuUtilizationAvailable_ = false;
    QString gpuUtilizationText_;

    QVariantList storageVolumes_;

    double networkDownloadBytesPerSecond_ = 0.0;
    double networkUploadBytesPerSecond_ = 0.0;
};
