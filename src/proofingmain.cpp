#include "proofingdownload.h"
#include "identity.h"

#include <QCoreApplication>
#include <QDebug>

#ifdef Q_OS_LINUX
#include <csignal>
#include <sys/prctl.h>
#include <unistd.h>
#endif

int main(int argc, char **argv)
{
    QCoreApplication app(argc, argv);
    app.setApplicationName(FolioIdentity::ApplicationName);
    app.setOrganizationName(FolioIdentity::OrganisationName);
    const auto args = app.arguments();
    if (args.size() != 3)
        return 2;
    bool validLanguage = false;
    bool validParent = false;
    const int language = args.at(1).toInt(&validLanguage);
    const int parent = args.at(2).toInt(&validParent);
    if (!validLanguage || !validParent || parent < 2)
        return 2;

#ifdef Q_OS_LINUX
    prctl(PR_SET_PDEATHSIG, SIGTERM);
    if (getppid() != parent)
        return 2;
#endif

    ProofingDownload download;
    QObject::connect(&download, &ProofingDownload::finished, &app, [&app](const QString &error) {
        if (!error.isEmpty())
            qWarning().noquote() << "FOLIO_DICTIONARY_DOWNLOAD_FAILED" << error;
        app.exit(error.isEmpty() ? 0 : 1);
    });
    qInfo() << "FOLIO_DICTIONARY_HELPER_STARTED" << language;
    QTimer::singleShot(0, &download, [&download, language] { download.start(language); });
    return app.exec();
}
