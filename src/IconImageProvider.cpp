#include "IconImageProvider.h"

#include <QIcon>
#include <QSize>
#include <QPainter>
#include <QPixmap>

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

    QPixmap pixmap = icon.pixmap(targetSize);

    if (!pixmap.isNull())
        return pixmap;

    pixmap = QPixmap(targetSize);
    pixmap.fill(QColor("#4A3568"));

    QPainter painter(&pixmap);
    painter.setRenderHint(QPainter::Antialiasing, true);
    painter.setPen(QColor("#D9C7FF"));
    painter.setFont(QFont("Sans", qMax(10, targetSize.height() / 3),
                          QFont::Bold));
    painter.drawText(pixmap.rect(), Qt::AlignCenter,
                     id.isEmpty() ? "?" : id.left(1).toUpper());

    return pixmap;
}
