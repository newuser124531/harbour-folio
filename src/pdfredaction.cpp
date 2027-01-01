#include "pdfredaction.h"

#include <QImage>
#include <QIODevice>
#include <QPainter>
#include <QPageLayout>
#include <QPageSize>
#include <QPdfWriter>

#include <cmath>

bool writeRedactedPdf(QIODevice *device, const QVector<QSizeF> &pages, const QMultiMap<int, QRectF> &masks,
                      const std::function<QImage(int, int)> &render, QString *error)
{
    if (pages.isEmpty() || masks.isEmpty())
        return false;
    // Render into new images. Pixels under a mark are overwritten before encoding.
    // The new PDF has no source streams, annotations, attachments or revisions.
    {
        constexpr int dpi = 216;
        QPdfWriter writer(device);
        writer.setResolution(dpi);
        writer.setCreator(QStringLiteral("Newuser Folio"));
        QPainter painter;
        for (int page = 0; page < pages.size(); ++page) {
            const QSizeF size = pages.at(page);
            const double longest = qMax(size.width(), size.height());
            const int pageDpi = size.isValid() && !size.isEmpty() && std::isfinite(longest)
                ? int(qMin(double(dpi), 4090.0 * 25.4 / longest)) : 0;
            QImage image = pageDpi > 0 ? render(page, pageDpi).convertToFormat(QImage::Format_RGB32) : QImage();
            if (image.isNull()) {
                *error = QStringLiteral("A page could not be rendered. No redacted copy was saved.");
                return false;
            }
            QPainter paintMask(&image);
            paintMask.setCompositionMode(QPainter::CompositionMode_Source);
            const double scaleX = image.width() / size.width(), scaleY = image.height() / size.height();
            for (const auto &mask : masks.values(page)) {
                const QRectF pixels(mask.x() * scaleX, mask.y() * scaleY, mask.width() * scaleX, mask.height() * scaleY);
                paintMask.fillRect(pixels.toAlignedRect(), Qt::black);
            }
            paintMask.end();
            if (!writer.setPageLayout(QPageLayout(QPageSize(size, QPageSize::Millimeter, QString(),
                                                           QPageSize::ExactMatch),
                                                   QPageLayout::Portrait, QMarginsF()))
                    || (page == 0 ? !painter.begin(&writer) : !writer.newPage()))
                return false;
            painter.drawImage(QRect(0, 0, writer.width(), writer.height()), image);
        }
        if (!painter.end())
            return false;
    }
    return true;
}
