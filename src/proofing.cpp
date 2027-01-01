#include "proofing.h"

#include <QCryptographicHash>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QNetworkAccessManager>
#include <QNetworkReply>
#include <QPointer>
#include <QNetworkRequest>
#include <QRegularExpression>
#include <QSaveFile>
#include <QStandardPaths>
#include <QTimer>

#include <algorithm>
#include <vector>

namespace {
constexpr auto Revision = "4743579990510ca71f443abf8a20d584d41be9dd";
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
const Language Languages[] = {
    {2057, "en_GB", "English (United Kingdom)", {
        {"en_GB.aff", "04755f317851defd8b9f77fd7e5d60f495221fad926d0df346cd9b61b646bfc2", 35311},
        {"en_GB.dic", "d8f51ca083c9b70be082c84051a6ddfda190804580487c510f2287199e9aeb67", 1226522},
        {"README_en_GB.txt", "8a736381614885b601c20168d0fbb2df7564fa43a239dca3723cb0a4cce60eef", 10063}
    }},
    {1031, "de_DE", "German (Germany)", {
        {"de_DE.aff", "c7a7d49f73394c8ffd189e9ebec065ad63f6a3feb15417dbf90b2dc68760227e", 19297},
        {"de_DE.dic", "b9080ec7c65bc2100a09c8e18bc373c99b724c31a0ce75c1377595c990678433", 4419945}
    }},
    {3082, "es_ES", "Spanish (Spain)", {
        {"es_ES.aff", "892039d59db11d747061b81c3a92a52d48ba0e055b5835af1943cbd3c2fba85b", 167135},
        {"es_ES.dic", "1ecb5856bc65a474715212b5e75b1e54013fff8c871aeba439c3d6ea7e7b3c3b", 703254}
    }},
    {1036, "fr_FR", "French (France)", {
        {"fr_FR.aff", "4730775ff4488c4a9aa4833393c8b2187126336eed766866300a58a75fe874f0", 201591},
        {"fr_FR.dic", "b99447ab2e655c1e4b64509cfd2e6c24821242bff1f971b49eac723e388a2d19", 1227095}
    }},
    {1040, "it_IT", "Italian (Italy)", {
        {"it_IT.aff", "951afaa19272f13555b8823e8bcf9ccf78f8fe1a07835bdfb912ab3e4d537c2b", 70054},
        {"it_IT.dic", "5334d7ec40efc6b69013db07f782212f977ab94a93ec4aabc8f31a9a7d4c9b82", 1295093}
    }},
    {1043, "nl_NL", "Dutch (Netherlands)", {
        {"nl_NL.aff", "0ee9233fe1c5785f9a803a05ac882e8363ac785c06fbd455af88ce0c0a57324b", 27835},
        {"nl_NL.dic", "0f84a60e27ac2b889eb156fbf928d51814790e7129b83bdd76e922187ae49cff", 1881078}
    }},
    {2070, "pt_PT", "Portuguese (Portugal)", {
        {"pt_PT.aff", "975a209fcc892cb382fa5f34a28c391a39668661ce373ae071287809c5fcae24", 95089},
        {"pt_PT.dic", "5d5d39460296152769fd5d21e4bf96f0ee91c79a62f401b3644e04972c947be6", 1474749},
        {"README_pt_PT.txt", "7eeba93bcda56daec9c4847d08e0147ab6c8238c7b3883a7fcca6b5ada02f1d7", 1113}
    }}
};

const Language *language(int lcid)
{
    const auto found = std::find_if(std::begin(Languages), std::end(Languages),
                                    [lcid](const Language &entry) { return entry.lcid == lcid; });
    return found == std::end(Languages) ? nullptr : found;
}

QString packRoot(const Language &pack)
{
    const QString appData = QStandardPaths::writableLocation(QStandardPaths::AppDataLocation);
    return appData.isEmpty() ? QString() : QDir(appData).filePath(QStringLiteral("proofing/") + QLatin1String(pack.locale));
}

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

bool verified(const QByteArray &data, const Asset &asset)
{
    return data.size() == asset.size
        && QCryptographicHash::hash(data, QCryptographicHash::Sha256).toHex() == asset.sha256;
}

bool writeFile(const QString &path, const QByteArray &bytes)
{
    QSaveFile file(path);
    return file.open(QIODevice::WriteOnly) && file.write(bytes) == bytes.size() && file.commit();
}
}

QString ProofingDownload::localeName(int lcid)
{
    const auto *pack = language(lcid);
    return pack ? QString::fromLatin1(pack->locale) : QString();
}

QString ProofingDownload::installedDirectory(int lcid)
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

QVariantList ProofingDownload::catalogue()
{
    QVariantList entries;
    for (const auto &pack : Languages) {
        const bool installed = !installedDirectory(pack.lcid).isEmpty();
        entries.append(QVariantMap{{"id", pack.lcid}, {"label", QString::fromLatin1(pack.label)}, {"installed", installed},
                        {"update", installed && activeRevision(pack) != QLatin1String(Revision)}});
    }
    return entries;
}

ProofingDownload::ProofingDownload(QObject *parent, QNetworkAccessManager *network)
    : QObject(parent), network_(network ? network : new QNetworkAccessManager(this))
{
    timeout_.setSingleShot(true);
    connect(&timeout_, &QTimer::timeout, this, [this] {
        stopReply();
        finish(QStringLiteral("The dictionary download timed out. Try again when connected."));
    });
}

ProofingDownload::~ProofingDownload()
{
    stopReply();
}

void ProofingDownload::start(int lcid)
{
    if (busy())
        return;
    const auto *pack = language(lcid);
    if (!pack || packRoot(*pack).isEmpty()) {
        emit finished(QStringLiteral("Could not prepare a folder for this dictionary."));
        return;
    }
    lcid_ = lcid;
    index_ = 0;
    for (size_t i = 0; i < pack->assets.size(); ++i)
        files_.append(QByteArray());
    next();
}

QString ProofingDownload::remove(int lcid)
{
    const auto *pack = language(lcid);
    if (!pack || packRoot(*pack).isEmpty() || busy())
        return QStringLiteral("The dictionary cannot be removed right now.");

    QDir root(packRoot(*pack));
    const QString active = root.filePath(QStringLiteral("active"));
    if (QFileInfo::exists(active) && !QFile::remove(active))
        return QStringLiteral("Could not deactivate the dictionary.");
    if (root.exists() && !root.removeRecursively())
        return QStringLiteral("The dictionary was deactivated, but some downloaded files could not be removed.");
    return {};
}

void ProofingDownload::next()
{
    const auto &pack = *language(lcid_);
    const Asset &asset = pack.assets.at(index_);
    const QUrl url(QStringLiteral("https://raw.githubusercontent.com/Euro-Office/dictionaries/%1/%2/%3")
                       .arg(QLatin1String(Revision), QLatin1String(pack.locale), QLatin1String(asset.name)));
    QNetworkRequest request(url);
    request.setRawHeader("Accept", "application/octet-stream");
    reply_ = network_->get(request);
    reply_->setReadBufferSize(64 * 1024);
    const QPointer<QNetworkReply> reply(reply_);
    connect(reply_, &QIODevice::readyRead, this, [this, reply] {
        if (reply && reply == reply_ && !readReply(reply)) {
            stopReply();
            finish(QStringLiteral("The dictionary download exceeded its expected size."));
        }
    });
    connect(reply_, &QNetworkReply::finished, this, [this, reply] {
        if (reply)
            complete(reply);
    }, Qt::QueuedConnection);
    if (reply_->isFinished())
        QTimer::singleShot(0, this, [this, reply] { if (reply) complete(reply); });
    timeout_.start(60000);
}

bool ProofingDownload::readReply(QNetworkReply *reply)
{
    auto &bytes = files_[index_];
    const int limit = language(lcid_)->assets.at(index_).size;
    bytes += reply->read(limit + 1 - bytes.size());
    return bytes.size() <= limit;
}

void ProofingDownload::complete(QNetworkReply *reply)
{
    if (reply != reply_)
        return;

    timeout_.stop();
    reply_ = nullptr;
    const auto &pack = *language(lcid_);
    const bool fits = readReply(reply);
    const bool received = reply->error() == QNetworkReply::NoError
        && reply->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt() == 200;
    reply->deleteLater();
    if (!received) {
        finish(QStringLiteral("Could not download the dictionary from Euro-Office. Try again when connected."));
        return;
    }
    if (!fits || !verified(files_.at(index_), pack.assets.at(index_))) {
        finish(QStringLiteral("The downloaded dictionary did not pass verification."));
        return;
    }
    ++index_;
    if (index_ < int(pack.assets.size())) {
        next();
        return;
    }

    const QDir root(packRoot(pack));
    const QDir target(root.filePath(QLatin1String(Revision)));
    const QString writeError = QStringLiteral("Could not save the dictionary.");
    if (!QDir().mkpath(target.path())) {
        finish(writeError);
        return;
    }
    for (int i = 0; i < int(pack.assets.size()); ++i) {
        const QString path = target.filePath(QLatin1String(pack.assets.at(i).name));
        if (!writeFile(path, files_.at(i))) {
            finish(writeError);
            return;
        }
    }
    // Keep the previous revision active until every new asset has been saved.
    finish(writeFile(root.filePath(QStringLiteral("active")), QByteArray(Revision)) ? QString() : writeError);
}

void ProofingDownload::stopReply()
{
    timeout_.stop();
    if (!reply_)
        return;

    auto *reply = reply_;
    // Qt can emit finished directly from abort(). Detach this reply first.
    reply_ = nullptr;
    disconnect(reply, nullptr, this, nullptr);
    reply->abort();
    reply->deleteLater();
}

void ProofingDownload::finish(const QString &error)
{
    files_.clear();
    index_ = 0;
    lcid_ = 0;
    emit finished(error);
}
