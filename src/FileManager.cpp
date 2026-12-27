#include "FileManager.h"

#include <QDir>
#include <QDirIterator>
#include <QFile>
#include <QFileInfo>
#include <QStorageInfo>
#include <QDateTime>
#include <QStandardPaths>
#include <QDesktopServices>
#include <QUrl>

namespace {

QString formatSize(quint64 bytes)
{
    const char *units[] = {"B", "KB", "MB", "GB", "TB"};
    double value = static_cast<double>(bytes);
    int unit = 0;

    while (value >= 1024.0 && unit < 4) {
        value /= 1024.0;
        ++unit;
    }

    if (unit == 0)
        return QString::number(bytes) + " B";

    return QString::number(value, 'f', value >= 10.0 ? 1 : 2) + " "
           + units[unit];
}

} // namespace

FileManager::FileManager(QObject *parent)
    : QObject(parent)
{
    m_currentPath = QDir::homePath();
    refresh();
}

QString FileManager::currentPath() const
{
    return m_currentPath;
}

QVariantList FileManager::entries() const
{
    return m_entries;
}

QVariantMap FileManager::storage() const
{
    return m_storage;
}

void FileManager::refresh()
{
    m_entries.clear();

    QDir directory(m_currentPath);

    if (!directory.exists()) {
        m_currentPath = QDir::homePath();
        directory.setPath(m_currentPath);
    }

    const QFileInfoList infos = directory.entryInfoList(
        QDir::AllEntries | QDir::NoDotAndDotDot,
        QDir::DirsFirst | QDir::Name
    );

    for (const QFileInfo &info : infos) {
        QVariantMap entry;
        entry["name"] = info.fileName();
        entry["path"] = info.absoluteFilePath();
        entry["isDir"] = info.isDir();
        entry["isSymlink"] = info.isSymLink();
        entry["size"] = info.isDir() ? 0 : static_cast<qulonglong>(info.size());
        entry["sizeText"] = info.isDir() ? "Folder"
                                         : formatSize(info.size());
        entry["modified"] = info.lastModified().toString("MMM d, yyyy  h:mm AP");
        entry["permissions"] = QString::number(
            static_cast<int>(info.permissions() & QFileDevice::ExeOwner),
            16
        );
        m_entries.append(entry);
    }

    QStorageInfo storageInfo(m_currentPath);
    m_storage.clear();
    m_storage["device"] = storageInfo.device();
    m_storage["fileSystem"] = storageInfo.fileSystemType();
    m_storage["name"] = storageInfo.displayName();
    m_storage["totalBytes"] = static_cast<qulonglong>(storageInfo.bytesTotal());
    m_storage["availableBytes"] =
        static_cast<qulonglong>(storageInfo.bytesAvailable());
    m_storage["usedBytes"] = static_cast<qulonglong>(
        qMax<qint64>(0, storageInfo.bytesTotal() - storageInfo.bytesFree())
    );

    emit currentPathChanged();
    emit entriesChanged();
    emit storageChanged();
}

void FileManager::navigateTo(const QString &path)
{
    QFileInfo info(path);

    if (!info.exists() || (!info.isDir() && !info.isSymLink())) {
        emit errorOccurred("The selected location does not exist.");
        return;
    }

    m_currentPath = info.absoluteFilePath();
    refresh();
}

void FileManager::navigateHome()
{
    navigateTo(QDir::homePath());
}

void FileManager::navigateUp()
{
    QDir directory(m_currentPath);

    if (directory.cdUp())
        navigateTo(directory.absolutePath());
}

QString FileManager::location(const QString &name) const
{
    if (name == "desktop")
        return QStandardPaths::writableLocation(
            QStandardPaths::DesktopLocation
        );
    if (name == "documents")
        return QStandardPaths::writableLocation(
            QStandardPaths::DocumentsLocation
        );
    if (name == "download")
        return QStandardPaths::writableLocation(
            QStandardPaths::DownloadLocation
        );
    if (name == "pictures")
        return QStandardPaths::writableLocation(
            QStandardPaths::PicturesLocation
        );
    if (name == "music")
        return QStandardPaths::writableLocation(
            QStandardPaths::MusicLocation
        );
    if (name == "movies")
        return QStandardPaths::writableLocation(
            QStandardPaths::MoviesLocation
        );

    return QDir::homePath();
}

bool FileManager::openPath(const QString &path)
{
    const QFileInfo info(path);
    const QString suffix =
        info.suffix().toLower();

    if (suffix == "deb") {
        emit debianPackageSelected(path);
        emit operationFinished("Opening package in Celestial Package Installer");
        return true;
    }

    if (suffix == "html" || suffix == "htm") {
        emit browserUrlSelected(
            QUrl::fromLocalFile(path).toString()
        );
        emit operationFinished("Opening page in Celestial Browser");
        return true;
    }

    const bool opened = QDesktopServices::openUrl(
        QUrl::fromLocalFile(path)
    );

    if (!opened)
        emit errorOccurred("No application is registered to open this file.");
    else
        emit operationFinished("Opening " + QFileInfo(path).fileName());

    return opened;
}

void FileManager::search(const QString &text)
{
    m_entries.clear();

    const QString query = text.trimmed();

    if (query.isEmpty()) {
        refresh();
        return;
    }

    QDirIterator iterator(
        m_currentPath,
        QDir::AllEntries | QDir::NoDotAndDotDot,
        QDirIterator::Subdirectories
    );

    int matches = 0;

    while (iterator.hasNext() && matches < 500) {
        const QString path = iterator.next();
        const QFileInfo info(path);

        if (!info.fileName().toLower().contains(query.toLower()))
            continue;

        QVariantMap entry;
        entry["name"] = info.fileName();
        entry["path"] = info.absoluteFilePath();
        entry["isDir"] = info.isDir();
        entry["isSymlink"] = info.isSymLink();
        entry["size"] = info.isDir() ? 0 : static_cast<qulonglong>(info.size());
        entry["sizeText"] = info.isDir() ? "Folder"
                                         : formatSize(info.size());
        entry["modified"] =
            info.lastModified().toString("MMM d, yyyy  h:mm AP");
        m_entries.append(entry);
        ++matches;
    }

    emit entriesChanged();
}

void FileManager::copyPaths(const QVariantList &paths)
{
    m_clipboardPaths.clear();

    for (const QVariant &path : paths)
        m_clipboardPaths.append(path.toString());

    m_clipboardCut = false;
    emit operationFinished(
        m_clipboardPaths.size() == 1 ? "File copied" : "Files copied"
    );
}

void FileManager::cutPaths(const QVariantList &paths)
{
    m_clipboardPaths.clear();

    for (const QVariant &path : paths)
        m_clipboardPaths.append(path.toString());

    m_clipboardCut = true;
    emit operationFinished(
        m_clipboardPaths.size() == 1 ? "File cut" : "Files cut"
    );
}

bool FileManager::copyPath(const QString &source, const QString &destination)
{
    QFileInfo sourceInfo(source);

    if (sourceInfo.isSymLink()) {
        const QString target = QFile::symLinkTarget(source);
        return QFile::link(target, destination);
    }

    if (sourceInfo.isDir()) {
        QDir destinationDir(destination);

        if (!destinationDir.exists()
            && !QDir().mkpath(destination)) {
            return false;
        }

        QDir sourceDir(source);
        const QFileInfoList children =
            sourceDir.entryInfoList(
                QDir::AllEntries | QDir::NoDotAndDotDot,
                QDir::Name
            );

        for (const QFileInfo &child : children) {
            if (!copyPath(
                    child.absoluteFilePath(),
                    destinationDir.filePath(child.fileName())
                )) {
                return false;
            }
        }

        QFile(destination).setPermissions(sourceInfo.permissions());
        return true;
    }

    if (!QFile::copy(source, destination))
        return false;

    return QFile::setPermissions(destination, sourceInfo.permissions());
}

bool FileManager::paste()
{
    if (m_clipboardPaths.isEmpty()) {
        emit errorOccurred("The clipboard is empty.");
        return false;
    }

    for (const QString &source : m_clipboardPaths) {
        QFileInfo sourceInfo(source);
        const QString destination =
            QDir(m_currentPath).filePath(sourceInfo.fileName());

        if (source == destination)
            continue;

        if (m_clipboardCut) {
            if (!QFile::rename(source, destination)) {
                emit errorOccurred("Could not move " + sourceInfo.fileName());
                return false;
            }
        } else {
            QString uniqueDestination = destination;
            int suffix = 1;

            while (QFileInfo::exists(uniqueDestination)) {
                uniqueDestination = QDir(m_currentPath).filePath(
                    sourceInfo.completeBaseName()
                    + " copy "
                    + QString::number(suffix)
                    + (sourceInfo.suffix().isEmpty()
                       ? ""
                       : "." + sourceInfo.suffix())
                );
                ++suffix;
            }

            if (!copyPath(source, uniqueDestination)) {
                emit errorOccurred("Could not copy " + sourceInfo.fileName());
                return false;
            }
        }
    }

    if (m_clipboardCut)
        m_clipboardPaths.clear();

    refresh();
    emit operationFinished("Paste completed");
    return true;
}

bool FileManager::renamePath(const QString &path, const QString &name)
{
    if (name.isEmpty() || name == "." || name == ".."
        || name.contains('/') || name.contains('\\')) {
        emit errorOccurred("Enter a valid file name.");
        return false;
    }

    QFileInfo info(path);
    const QString destination =
        info.absoluteDir().filePath(name);

    if (destination == path)
        return true;

    if (QFileInfo::exists(destination)) {
        emit errorOccurred("A file or folder with that name already exists.");
        return false;
    }

    if (!QFile::rename(path, destination)) {
        emit errorOccurred("Could not rename " + info.fileName());
        return false;
    }

    refresh();
    emit operationFinished("Renamed to " + name);
    return true;
}

bool FileManager::removePath(const QString &path)
{
    QFileInfo info(path);

    if (info.isDir() && !info.isSymLink())
        return QDir(path).removeRecursively();

    return QFile::remove(path);
}

void FileManager::deletePaths(const QVariantList &paths)
{
    int deleted = 0;

    for (const QVariant &path : paths) {
        if (removePath(path.toString()))
            ++deleted;
    }

    refresh();

    if (deleted == paths.size())
        emit operationFinished(
            deleted == 1 ? "Item deleted" : "Items deleted"
        );
    else
        emit errorOccurred("Some items could not be deleted.");
}

QVariantMap FileManager::properties(const QString &path) const
{
    QVariantMap result;
    QFileInfo info(path);

    result["name"] = info.fileName();
    result["path"] = info.absoluteFilePath();
    result["location"] = info.absolutePath();
    result["type"] = info.isDir() ? "Folder" : info.suffix().isEmpty()
                                             ? "File"
                                             : info.suffix().toUpper() + " file";
    result["size"] = info.isDir() ? "Folder" : formatSize(info.size());
    result["modified"] =
        info.lastModified().toString("MMMM d, yyyy  h:mm:ss AP");
    result["readable"] = info.isReadable();
    result["writable"] = info.isWritable();
    result["executable"] = info.isExecutable();

    return result;
}
