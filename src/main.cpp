#include "office.h"
#include "activation.h"
#include "documentinput.h"
#include "identity.h"
#include "sourcestyler.h"
#include "uilanguage.h"

#include <QDBusConnection>
#include <QDBusConnectionInterface>
#include <QDBusError>
#include <QDBusMessage>
#include <QFileInfo>
#include <QGuiApplication>
#include <QDebug>
#include <QQmlContext>
#include <QQmlEngine>
#include <QQuickView>
#include <QTimer>
#include <QUrl>
#include <sailfishapp.h>

#include <memory>

namespace {
bool hasRunningInstance(const QDBusConnection &bus)
{
    return bus.interface() && bus.interface()->isServiceRegistered(FolioIdentity::Service).value();
}

int forwardToInstance(const QDBusConnection &bus, const QStringList &args)
{
    QDBusMessage forward = QDBusMessage::createMethodCall(FolioIdentity::Service, FolioIdentity::Object,
        FolioIdentity::Interface, args.isEmpty() ? QStringLiteral("Activate") : QStringLiteral("Open"));
    if (!args.isEmpty())
        forward << args;
    forward << QVariantMap{};
    const QDBusMessage reply = bus.call(forward, QDBus::Block, 5000);
    if (reply.type() == QDBusMessage::ReplyMessage)
        return 0;
    qWarning() << "Newuser Folio could not activate the running instance:" << reply.errorMessage();
    return 1;
}
}

int main(int argc, char **argv)
{
    std::unique_ptr<QGuiApplication> app(SailfishApp::application(argc, argv));
    app->setApplicationName(FolioIdentity::ApplicationName);
    app->setApplicationDisplayName(QStringLiteral("Newuser Folio"));
    app->setOrganizationName(FolioIdentity::OrganisationName);
    app->setApplicationVersion(QStringLiteral(OFFICEFISH_VERSION));
    QStringList args = app->arguments().mid(1);
    const bool dbusLaunch = args.removeAll(QStringLiteral("--dbus")) > 0;
    for (QString &arg : args) {
        if (QUrl(arg).scheme().isEmpty())
            arg = QFileInfo(arg).absoluteFilePath();
    }
    QDBusConnection bus = QDBusConnection::sessionBus();
    if (!dbusLaunch && hasRunningInstance(bus))
        return forwardToInstance(bus, args);

    UiLanguage language;
    app->installTranslator(&language);
    qmlRegisterType<SourceStyler>("Folio", 1, 0, "SourceStyler");
    qmlRegisterType<DocumentInput>("Folio", 1, 0, "DocumentInput");
    std::unique_ptr<QQuickView> view(SailfishApp::createView());
    DocumentActivation activation(view.get());
    auto *provider = new FrameProvider;
    view->engine()->addImageProvider(FolioIdentity::ApplicationName, provider);
    Office office(provider);
    view->rootContext()->setContextProperty(QStringLiteral("office"), &office);
    view->rootContext()->setContextProperty(QStringLiteral("officeLanguage"), &language);
    view->rootContext()->setContextProperty(QStringLiteral("documentActivation"), &activation);
    view->setSource(SailfishApp::pathTo(QStringLiteral("qml/harbour-folio.qml")));
    if (view->status() == QQuickView::Error)
        return 1;

    // Export the object before claiming the name so callers can open files immediately.
    const bool objectRegistered = bus.registerObject(FolioIdentity::Object, &activation, QDBusConnection::ExportAllSlots);
    const bool registered = objectRegistered && bus.registerService(FolioIdentity::Service);
    if (!registered && dbusLaunch) {
        const QDBusError error = bus.lastError();
        qWarning() << "Newuser Folio could not register its D-Bus" << (objectRegistered ? "service" : "object")
                   << error.name() << error.message();
        return 1;
    }
    if (!registered && hasRunningInstance(bus))
        return forwardToInstance(bus, args);

    if (!registered)
        qWarning() << "Newuser Folio D-Bus activation unavailable:" << bus.lastError().message();

    if (!dbusLaunch) {
        view->show();
        QTimer::singleShot(0, &activation, [&activation, args] { activation.Open(args, {}); });
    }
    return app->exec();
}
