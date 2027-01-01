#include "wordcomparison.h"

#include <QStringList>
#include <QVariantMap>
#include <QVector>

namespace {
QStringList paragraphs(QString content)
{
    content.replace(QStringLiteral("\r\n"), QStringLiteral("\n"));
    content.replace(QLatin1Char('\r'), QLatin1Char('\n'));
    return content.split(QLatin1Char('\n'));
}
}

QVariantList compareWordText(const QString &earlier, const QString &current)
{
    const auto old = paragraphs(earlier);
    const auto now = paragraphs(current);
    int head = 0;
    while (head < old.size() && head < now.size() && old.at(head) == now.at(head))
        ++head;
    int endOld = old.size(), endNow = now.size();
    while (endOld > head && endNow > head && old.at(endOld - 1) == now.at(endNow - 1)) {
        --endOld;
        --endNow;
    }

    QVariantList changes;
    int oldAt = head, newAt = head, oldStart = head, newStart = head;
    auto appendChange = [&] {
        if (oldStart == oldAt && newStart == newAt)
            return;
        changes.append(QVariantMap{{"earlierLine", oldStart + 1}, {"currentLine", newStart + 1},
            {"removed", old.mid(oldStart, oldAt - oldStart).join(QLatin1Char('\n'))},
            {"added", now.mid(newStart, newAt - newStart).join(QLatin1Char('\n'))},
            {"hasRemoved", oldStart != oldAt}, {"hasAdded", newStart != newAt}});
    };

    // Bound the quadratic table on a phone. Large unrelated sections are still
    // shown in full, as one replacement after removing the common ends.
    const int rows = endOld - head + 1, stride = endNow - head + 1;
    if (rows == 1 || stride == 1 || qint64(rows) * stride > 4000000) {
        oldAt = endOld;
        newAt = endNow;
        appendChange();
        return changes;
    }

    QVector<int> common(rows * stride);
    auto index = [&](int a, int b) { return (a - head) * stride + b - head; };
    for (int a = endOld - 1; a >= head; --a) {
        for (int b = endNow - 1; b >= head; --b) {
            common[index(a, b)] = old.at(a) == now.at(b) ? common.at(index(a + 1, b + 1)) + 1
                : qMax(common.at(index(a + 1, b)), common.at(index(a, b + 1)));
        }
    }
    while (oldAt < endOld && newAt < endNow) {
        if (old.at(oldAt) == now.at(newAt)) {
            appendChange();
            oldStart = ++oldAt;
            newStart = ++newAt;
        } else if (common.at(index(oldAt + 1, newAt)) >= common.at(index(oldAt, newAt + 1))) {
            ++oldAt;
        } else {
            ++newAt;
        }
    }
    oldAt = endOld;
    newAt = endNow;
    appendChange();
    return changes;
}
