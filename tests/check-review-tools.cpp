#include "pdfredaction.h"
#include "wordcomparison.h"

#include <QFile>
#include <QImage>
#include <QPainter>

#include <cstdlib>

int main(int argc, char **argv)
{
    const auto diff = compareWordText(QStringLiteral("first\r\nold\r\nlast"),
                                      QStringLiteral("first\nnew\nlast\nadded"));
    if (diff.size() != 2 || diff.at(0).toMap().value("removed") != QStringLiteral("old")
            || diff.at(0).toMap().value("added") != QStringLiteral("new")
            || diff.at(1).toMap().value("added") != QStringLiteral("added")
            || !compareWordText(QStringLiteral("same"), QStringLiteral("same")).isEmpty())
        return EXIT_FAILURE;
    if (argc != 2)
        return EXIT_FAILURE;
    QFile pdf(QString::fromLocal8Bit(argv[1]));
    const QVector<QSizeF> pages{{105, 148}, {148, 105}};
    QMultiMap<int, QRectF> masks;
    masks.insert(0, QRectF(10, 10, 20, 12));
    masks.insert(1, QRectF(80, 60, 20, 12));
    QString error;
    if (!pdf.open(QIODevice::WriteOnly)
            || !writeRedactedPdf(&pdf, pages, masks, [&](int page, int dpi) {
                const qreal scale = dpi / 25.4;
                const auto size = pages.at(page);
                QImage image(qRound(size.width() * scale), qRound(size.height() * scale), QImage::Format_RGB32);
                image.fill(Qt::white);
                QPainter painter(&image);
                const auto mark = masks.value(page);
                painter.fillRect(QRectF((mark.x() + 3) * scale, (mark.y() + 2) * scale,
                                        (mark.width() - 6) * scale, (mark.height() - 4) * scale), Qt::red);
                painter.end();
                return image;
            }, &error)
            || !pdf.flush())
        return EXIT_FAILURE;
    return EXIT_SUCCESS;
}
