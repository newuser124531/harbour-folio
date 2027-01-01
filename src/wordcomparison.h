#pragma once

#include <QString>
#include <QVariantList>

// Compares extracted document paragraphs without changing either document.
QVariantList compareWordText(const QString &earlier, const QString &current);
