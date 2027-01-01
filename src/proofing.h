#pragma once

#include <QByteArray>
#include <QList>
#include <QString>
#include <QVariantList>
#include <QVariantMap>

#include <vector>

namespace Proofing {
struct Asset {
    const char *name;
    const char *sha256;
    int size;
};
struct Language {
    int lcid;
    const char *locale;
    const char *label;
    std::vector<Asset> assets;
};

const char *revision();
const Language *language(int lcid);
int fallbackLanguage(int lcid);
QVariantMap languageFallbacks();
QString packRoot(const Language &pack);
bool verified(const QByteArray &data, const Asset &asset);
QString install(const Language &pack, const QList<QByteArray> &files);

QVariantList catalogue();
QString installedDirectory(int lcid);
QString localeName(int lcid);
QString remove(int lcid);
}
