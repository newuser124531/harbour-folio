#include "proofingprocess.h"

#include <QCoreApplication>
#include <QDebug>

#include <utility>

ProofingProcess::ProofingProcess(QString executable, QObject *parent)
    : QObject(parent), executable_(std::move(executable))
{
    timeout_.setSingleShot(true);
    process_.setProcessChannelMode(QProcess::ForwardedErrorChannel);
    process_.setStandardOutputFile(QProcess::nullDevice());

    connect(&timeout_, &QTimer::timeout, this, [this] {
        timedOut_ = true;
        process_.kill();
    });
    connect(&process_, &QProcess::errorOccurred, this, [this](QProcess::ProcessError error) {
        if (error == QProcess::FailedToStart) {
            qWarning() << "FOLIO_DICTIONARY_HELPER_FAILED_TO_START";
            finish(QStringLiteral("Could not start the dictionary downloader."));
        }
    });
    connect(&process_, static_cast<void (QProcess::*)(int, QProcess::ExitStatus)>(&QProcess::finished), this,
            [this](int code, QProcess::ExitStatus status) {
        if (timedOut_) {
            finish(QStringLiteral("The dictionary download timed out."));
        } else if (status == QProcess::CrashExit) {
            qWarning() << "FOLIO_DICTIONARY_HELPER_CRASH" << code;
            finish(QStringLiteral("The dictionary download stopped."));
        } else {
            finish(code == 0 ? QString() : QStringLiteral("Could not download or verify the dictionary."));
        }
    });
}

ProofingProcess::~ProofingProcess()
{
    process_.disconnect(this);
    if (process_.state() != QProcess::NotRunning) {
        process_.kill();
        process_.waitForFinished(1000);
    }
}

void ProofingProcess::start(int lcid)
{
    if (busy())
        return;
    active_ = true;
    timedOut_ = false;
    emit busyChanged();
    // The helper already times out idle transfers. Allow time for larger dictionaries.
    timeout_.start(600000);
    process_.start(executable_, {QString::number(lcid), QString::number(QCoreApplication::applicationPid())});
}

void ProofingProcess::finish(const QString &error)
{
    if (!active_)
        return;
    timeout_.stop();
    active_ = false;
    emit busyChanged();
    emit finished(error);
}
