#include "proofing.h"
#include "proofingdownload.h"
#include "proofingprocess.h"

#include <QCoreApplication>
#include <QDir>
#include <QEventLoop>
#include <QFile>
#include <QFileInfo>
#include <QNetworkAccessManager>
#include <QNetworkReply>
#include <QNetworkRequest>
#include <QStandardPaths>
#include <QTemporaryDir>

#include <algorithm>
#include <cstring>
#include <csignal>

#ifdef Q_OS_LINUX
#include <sys/resource.h>
#endif

namespace {
class Reply final : public QNetworkReply
{
public:
    Reply(const QNetworkRequest &request, QByteArray bytes, bool offline, QObject *parent)
        : QNetworkReply(parent), bytes_(std::move(bytes))
    {
        setRequest(request);
        setUrl(request.url());
        setAttribute(QNetworkRequest::HttpStatusCodeAttribute, 200);
        open(QIODevice::ReadOnly);
        QTimer::singleShot(0, this, [this, offline] {
            if (offline)
                setError(QNetworkReply::HostNotFoundError, QStringLiteral("Offline"));
            else
                emit readyRead();
            if (!isFinished()) {
                setFinished(true);
                emit finished();
            }
        });
    }

    void abort() override
    {
        setError(QNetworkReply::OperationCanceledError, QStringLiteral("Aborted"));
        setFinished(true);
        emit finished();
    }

    qint64 bytesAvailable() const override { return bytes_.size() - offset_ + QNetworkReply::bytesAvailable(); }

protected:
    qint64 readData(char *dest, qint64 maximum) override
    {
        const auto count = std::min(maximum, qint64(bytes_.size()) - offset_);
        if (count <= 0)
            return -1;
        std::memcpy(dest, bytes_.constData() + offset_, size_t(count));
        offset_ += count;
        return count;
    }

private:
    QByteArray bytes_;
    qint64 offset_ = 0;
};

class TestNetwork final : public QNetworkAccessManager
{
public:
    QByteArray bytes;
    QString fixtures;
    bool offline = false;

protected:
    QNetworkReply *createRequest(Operation, const QNetworkRequest &request, QIODevice *) override
    {
        if (fixtures.isEmpty())
            return new Reply(request, bytes, offline, this);
        QFile file(QDir(fixtures).filePath(request.url().fileName()));
        return new Reply(request, file.open(QIODevice::ReadOnly) ? file.readAll() : QByteArray(), false, this);
    }
};

bool writeFile(const QString &path, const QByteArray &data)
{
    QFile file(path);
    return file.open(QIODevice::WriteOnly) && file.write(data) == data.size();
}

bool checkDownload(ProofingDownload &download, const QString &expected)
{
    QEventLoop loop;
    QTimer watchdog;
    watchdog.setSingleShot(true);
    QObject::connect(&watchdog, &QTimer::timeout, &loop, &QEventLoop::quit);
    int completions = 0;
    QString result;
    const auto connection = QObject::connect(&download, &ProofingDownload::finished, &loop, [&](const QString &error) {
        ++completions;
        result = error;
        loop.quit();
    });
    watchdog.start(3000);
    download.start(2057);
    if (completions == 0)
        loop.exec();
    QCoreApplication::processEvents();
    QObject::disconnect(connection);
    return completions == 1 && !download.busy() && result == expected;
}

bool checkProcess(ProofingProcess &process, int lcid, const QString &expected)
{
    QEventLoop loop;
    QTimer watchdog;
    watchdog.setSingleShot(true);
    QObject::connect(&watchdog, &QTimer::timeout, &loop, &QEventLoop::quit);
    int busyChanges = 0;
    int completions = 0;
    QString result;
    const auto busy = QObject::connect(&process, &ProofingProcess::busyChanged, &loop, [&] { ++busyChanges; });
    const auto done = QObject::connect(&process, &ProofingProcess::finished, &loop, [&](const QString &error) {
        ++completions;
        result = error;
        loop.quit();
    });
    watchdog.start(3000);
    process.start(lcid);
    if (!completions)
        loop.exec();
    QCoreApplication::processEvents();
    QObject::disconnect(busy);
    QObject::disconnect(done);
    return completions == 1 && busyChanges == 2 && !process.busy() && result == expected;
}
}

int main(int argc, char **argv)
{
    // The parent invokes this same test executable to exercise the real process boundary.
    if (argc == 3) {
        const auto code = QByteArray(argv[1]);
        if (code == "2057") {
#ifdef Q_OS_LINUX
            const struct rlimit noCore {0, 0};
            setrlimit(RLIMIT_CORE, &noCore);
#endif
            std::raise(SIGABRT);
            return 7;
        }
        return code == "2070" ? 0 : 1;
    }

    QTemporaryDir storage;
    if (!storage.isValid())
        return 1;
    qputenv("XDG_DATA_HOME", QFile::encodeName(storage.path()));
    QCoreApplication app(argc, argv);
    app.setApplicationName(QStringLiteral("folio-proofing-check"));

    const auto aliases = Proofing::languageFallbacks();
    if (Proofing::catalogue().size() != 49 || Proofing::localeName(10266) != QStringLiteral("sr_Cyrl_RS")
            || Proofing::localeName(2051) != QStringLiteral("ca_ES_valencia")
            || Proofing::fallbackLanguage(1033) != aliases.value("9").toInt()
            || Proofing::fallbackLanguage(3073) != aliases.value("1").toInt())
        return 10;

    const QString root = QDir(QStandardPaths::writableLocation(QStandardPaths::AppDataLocation))
                             .filePath(QStringLiteral("proofing/en_GB"));
    const QByteArray oldRevision(40, 'a');
    const QString old = QDir(root).filePath(QString::fromLatin1(oldRevision));
    if (!QDir().mkpath(old) || !writeFile(old + "/en_GB.aff", "previous")
            || !writeFile(old + "/en_GB.dic", "previous")
            || !writeFile(root + "/active", oldRevision))
        return 2;

    TestNetwork network;
    ProofingDownload download(nullptr, &network);
    network.bytes = QByteArray(40000, 'x');
    if (!checkDownload(download, QStringLiteral("The dictionary download exceeded its expected size.")))
        return 3;
    network.offline = true;
    network.bytes.clear();
    if (!checkDownload(download, QStringLiteral("Could not download the dictionary from Euro-Office. Try again when connected.")))
        return 4;
    network.offline = false;
    network.bytes = "invalid";
    if (!checkDownload(download, QStringLiteral("The downloaded dictionary did not pass verification."))
            || Proofing::installedDirectory(2057) != old)
        return 5;
    if (argc > 1) {
        network.fixtures = QString::fromLocal8Bit(argv[1]);
        if (!checkDownload(download, {}) || Proofing::installedDirectory(2057).isEmpty()
                || Proofing::installedDirectory(2057) == old)
            return 6;
    }
    if (!Proofing::remove(2057).isEmpty() || !Proofing::installedDirectory(2057).isEmpty()
            || QFileInfo::exists(root))
        return 7;

    ProofingProcess process(QCoreApplication::applicationFilePath());
    if (!checkProcess(process, 2057, QStringLiteral("The dictionary download stopped."))
            || !checkProcess(process, 2070, {})
            || !checkProcess(process, 1031, QStringLiteral("Could not download or verify the dictionary.")))
        return 8;
    ProofingProcess missing(QDir(root).filePath(QStringLiteral("missing-helper")));
    if (!checkProcess(missing, 2057, QStringLiteral("Could not start the dictionary downloader.")))
        return 9;
    return 0;
}
