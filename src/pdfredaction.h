#pragma once

#include <QMap>
#include <QRectF>
#include <QVector>

#include <functional>

class QImage;
class QIODevice;

bool writeRedactedPdf(QIODevice *device, const QVector<QSizeF> &pages, const QMultiMap<int, QRectF> &masks,
                      const std::function<QImage(int, int)> &render, QString *error);
