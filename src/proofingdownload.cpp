#include "proofingdownload.h"
#include "proofing.h"

#include <QNetworkAccessManager>
#include <QNetworkReply>
#include <QNetworkRequest>
#include <QPointer>

ProofingDownload::ProofingDownload(QObject *parent, QNetworkAccessManager *network)
    : QObject(parent), network_(network ? network : new QNetworkAccessManager(this))
{
    timeout_.setSingleShot(true);
    timeout_.setInterval(60000);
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
    const auto *pack = Proofing::language(lcid);
    if (!pack || Proofing::packRoot(*pack).isEmpty()) {
        emit finished(QStringLiteral("Could not prepare a folder for this dictionary."));
        return;
    }
    lcid_ = lcid;
    index_ = 0;
    for (size_t i = 0; i < pack->assets.size(); ++i)
        files_.append(QByteArray());
    next();
}

void ProofingDownload::next()
{
    const auto &pack = *Proofing::language(lcid_);
    const auto &asset = pack.assets.at(index_);
    const QUrl url(QStringLiteral("https://raw.githubusercontent.com/Euro-Office/dictionaries/%1/%2/%3")
                       .arg(QLatin1String(Proofing::revision()), QLatin1String(pack.locale), QLatin1String(asset.name)));
    QNetworkRequest request(url);
    request.setRawHeader("Accept", "application/octet-stream");
    reply_ = network_->get(request);
    reply_->setReadBufferSize(64 * 1024);
    const QPointer<QNetworkReply> reply(reply_);
    connect(reply_, &QIODevice::readyRead, this, [this, reply] {
        if (!reply || reply != reply_)
            return;
        if (!readReply(reply)) {
            stopReply();
            finish(QStringLiteral("The dictionary download exceeded its expected size."));
        } else {
            timeout_.start();
        }
    });
    connect(reply_, &QNetworkReply::finished, this, [this, reply] {
        if (reply)
            complete(reply);
    }, Qt::QueuedConnection);
    if (reply_->isFinished())
        QTimer::singleShot(0, this, [this, reply] { if (reply) complete(reply); });
    timeout_.start();
}

bool ProofingDownload::readReply(QNetworkReply *reply)
{
    auto &bytes = files_[index_];
    const int limit = Proofing::language(lcid_)->assets.at(index_).size;
    bytes += reply->read(limit + 1 - bytes.size());
    return bytes.size() <= limit;
}

void ProofingDownload::complete(QNetworkReply *reply)
{
    if (reply != reply_)
        return;

    timeout_.stop();
    reply_ = nullptr;
    const auto &pack = *Proofing::language(lcid_);
    const bool fits = readReply(reply);
    const bool received = reply->error() == QNetworkReply::NoError
        && reply->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt() == 200;
    reply->deleteLater();
    if (!received) {
        finish(QStringLiteral("Could not download the dictionary from Euro-Office. Try again when connected."));
        return;
    }
    if (!fits || !Proofing::verified(files_.at(index_), pack.assets.at(index_))) {
        finish(QStringLiteral("The downloaded dictionary did not pass verification."));
        return;
    }
    ++index_;
    if (index_ < int(pack.assets.size())) {
        next();
        return;
    }

    finish(Proofing::install(pack, files_));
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
