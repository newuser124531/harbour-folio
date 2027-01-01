#include "proofing.h"

#include <QCryptographicHash>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QRegularExpression>
#include <QSaveFile>
#include <QStandardPaths>

#include <algorithm>
#include <utility>
#include <vector>

namespace Proofing {
namespace {
constexpr auto Revision = "4743579990510ca71f443abf8a20d584d41be9dd";
const Language Languages[] = {
#include "proofingcatalogue.inc"
};
// Exact matches take precedence. Low IDs also match the primary language of a regional tag.
constexpr std::pair<int, int> LanguageFallbacks[] = {
    {1, 1025}, {9, 2057}, {1034, 3082}, {2074, 9242}, {3098, 10266},
};

QString activeRevision(const Language &pack)
{
    const QString root = packRoot(pack);
    if (root.isEmpty())
        return {};
    QFile pointer(QDir(root).filePath(QStringLiteral("active")));
    if (!pointer.open(QIODevice::ReadOnly) || pointer.size() != 40)
        return {};
    const QString revision = QString::fromLatin1(pointer.readAll());
    static const QRegularExpression valid(QStringLiteral("^[0-9a-f]{40}$"));
    return valid.match(revision).hasMatch() ? revision : QString();
}

bool writeFile(const QString &path, const QByteArray &bytes)
{
    QSaveFile file(path);
    return file.open(QIODevice::WriteOnly) && file.write(bytes) == bytes.size() && file.commit();
}
}

const Language *language(int lcid)
{
    const auto found = std::find_if(std::begin(Languages), std::end(Languages),
                                    [lcid](const Language &entry) { return entry.lcid == lcid; });
    return found == std::end(Languages) ? nullptr : found;
}

int fallbackLanguage(int lcid)
{
    for (const auto &fallback : LanguageFallbacks) {
        if (fallback.first == lcid || fallback.first == (lcid & 1023))
            return fallback.second;
    }
    return lcid;
}

QVariantMap languageFallbacks()
{
    QVariantMap aliases;
    for (const auto &fallback : LanguageFallbacks)
        aliases.insert(QString::number(fallback.first), fallback.second);
    return aliases;
}

QString packRoot(const Language &pack)
{
    const QString appData = QStandardPaths::writableLocation(QStandardPaths::AppDataLocation);
    return appData.isEmpty() ? QString() : QDir(appData).filePath(QStringLiteral("proofing/") + QLatin1String(pack.locale));
}

const char *revision()
{
    return Revision;
}

bool verified(const QByteArray &data, const Asset &asset)
{
    return data.size() == asset.size
        && QCryptographicHash::hash(data, QCryptographicHash::Sha256).toHex() == asset.sha256;
}

QString localeName(int lcid)
{
    const auto *pack = language(lcid);
    return pack ? QString::fromLatin1(pack->locale) : QString();
}

QString installedDirectory(int lcid)
{
    const auto *pack = language(lcid);
    if (!pack)
        return {};
    const QString revision = activeRevision(*pack);
    if (revision.isEmpty())
        return {};
    const QDir directory(QDir(packRoot(*pack)).filePath(revision));
    const QString locale = QLatin1String(pack->locale);
    return QFileInfo(directory.filePath(locale + ".aff")).isFile()
        && QFileInfo(directory.filePath(locale + ".dic")).isFile() ? directory.path() : QString();
}

QVariantList catalogue()
{
    QVariantList entries;
    for (const auto &pack : Languages) {
        const QString path = installedDirectory(pack.lcid);
        const bool installed = !path.isEmpty();
        const QDir directory(path);
        const bool update = installed && (directory.dirName() != QLatin1String(Revision)
            || std::any_of(pack.assets.begin(), pack.assets.end(), [&directory](const Asset &asset) {
                return !directory.exists(QLatin1String(asset.name));
            }));
        entries.append(QVariantMap{{"id", pack.lcid}, {"label", QString::fromUtf8(pack.label)},
                        {"installed", installed}, {"update", update}});
    }
    return entries;
}

QString install(const Language &pack, const QList<QByteArray> &files)
{
    if (size_t(files.size()) != pack.assets.size())
        return QStringLiteral("The dictionary download is incomplete.");
    const QDir root(packRoot(pack));
    const QDir target(root.filePath(QLatin1String(Revision)));
    const QString error = QStringLiteral("Could not save the dictionary.");
    if (packRoot(pack).isEmpty() || !QDir().mkpath(target.path()))
        return error;
    for (int i = 0; i < files.size(); ++i) {
        const auto &asset = pack.assets.at(i);
        if (!verified(files.at(i), asset))
            return QStringLiteral("The downloaded dictionary did not pass verification.");
        if (!writeFile(target.filePath(QLatin1String(asset.name)), files.at(i)))
            return error;
    }
    // Activate only after the entire revision has been verified and written.
    return writeFile(root.filePath(QStringLiteral("active")), QByteArray(Revision)) ? QString() : error;
}

QString remove(int lcid)
{
    const auto *pack = language(lcid);
    if (!pack || packRoot(*pack).isEmpty())
        return QStringLiteral("The dictionary cannot be removed right now.");

    QDir root(packRoot(*pack));
    const QString active = root.filePath(QStringLiteral("active"));
    if (QFileInfo::exists(active) && !QFile::remove(active))
        return QStringLiteral("Could not deactivate the dictionary.");
    if (root.exists() && !root.removeRecursively())
        return QStringLiteral("The dictionary was deactivated, but some downloaded files could not be removed.");
    return {};
}

}
