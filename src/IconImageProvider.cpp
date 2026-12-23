#include "IconImageProvider.h"

#include <QIcon>
#include <QSize>

IconImageProvider::IconImageProvider()
    : QQuickImageProvider(QQuickImageProvider::Pixmap)
{
}

QPixmap IconImageProvider::requestPixmap(
    const QString &id,
    QSize *size,
    const QSize &requestedSize
)
{
    const QSize targetSize = requestedSize.isValid()
        ? requestedSize
        : QSize(48, 48);

    QIcon icon = QIcon::fromTheme(
        id,
        QIcon::fromTheme("application-x-executable")
    );

    if (size)
        *size = targetSize;

    return icon.pixmap(targetSize);
}
