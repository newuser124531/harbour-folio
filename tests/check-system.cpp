#include "conversionprocess.h"
#include "identity.h"
#include "uilanguage.h"

#include <QCoreApplication>
#include <QFile>
#include <QLocale>
#include <QTemporaryDir>

#include <chrono>
#include <iostream>
#include <thread>

namespace {
bool check(bool passed, const char *description)
{
    if (!passed)
        std::cerr << description << '\n';
    return passed;
}

bool languageChecks()
{
    UiLanguage initial;
    const auto choices = initial.choices();
    bool ok = check(choices.size() == 47, "The interface language list must match the companion apps");
    ok &= check(!initial.select("invalid-language"), "An unknown language was accepted");
    QJsonArray supported;
    for (const auto &choice : choices) {
        const auto code = choice.toMap().value("code").toString();
        supported.append(QJsonArray{code});
        ok &= check(initial.select(code), "Could not persist a supported language");
        UiLanguage onRestart;
        ok &= check(onRestart.active() == code, "Restart failed to load the selected language");
        QCoreApplication::installTranslator(&onRestart);
        const auto openFile = QCoreApplication::translate("Folio", "Open file");
        if (code != "en") {
            const bool translated = !openFile.isEmpty() && openFile != "Open file";
            if (!translated)
                std::cerr << "Missing translation for 'Open file' in " << code.toStdString() << '\n';
            ok &= translated;
        } else {
            ok &= check(QLocale().name() == "en_GB", "English must use en_GB");
            ok &= check(openFile == "Open file", "English must use the source text");
        }
        ok &= check(QCoreApplication::translate("Folio", "Untranslated command") == "Untranslated command",
                    "Missing translations should fall back to the source text");
        QCoreApplication::removeTranslator(&onRestart);
    }
    ok &= check(UiLanguage::match({"zh-Hant-HK"}, supported) == "zh-HK", "Hong Kong Chinese alias failed");
    ok &= check(UiLanguage::match({"zh-TW"}, supported) == "zh-Hant", "Traditional Chinese matching failed");
    ok &= check(UiLanguage::match({"yue-HK"}, supported) == "yue", "Cantonese matching failed");
    ok &= check(UiLanguage::match({"unknown", "pt-BR"}, supported) == "pt", "Preferred-language fallback failed");
    ok &= check(UiLanguage::match({"unknown"}, supported) == "en", "English fallback failed");
    return ok;
}

bool conversionChecks(const QString &directory)
{
    ConversionProcess conversion;
    bool ok = true;
    conversion.begin();
    unsigned int firstRun = 0;
    std::thread cancel;
    const int interrupted = conversion.run("/bin/sh", {"-c", "exec sleep 10"}, directory, [&](unsigned int id) {
        if (id) {
            firstRun = id;
            cancel = std::thread([&conversion, id] {
                std::this_thread::sleep_for(std::chrono::milliseconds(100));
                conversion.cancel(id);
            });
        }
    }, 3000);
    if (cancel.joinable())
        cancel.join();
    ok &= check(firstRun && interrupted != 0 && conversion.cancelled(), "Running converter did not cancel");
    ok &= check(conversion.run("/bin/sh", {"-c", "exit 0"}, directory, [](unsigned int) {}) != 0,
                "A cancelled conversion must suppress further children until the next operation");
    conversion.begin();
    unsigned int nextRun = 0;
    const auto completed = conversion.run("/bin/sh", {"-c", "exit 42"}, directory, [&](unsigned int id) {
        if (id)
            nextRun = id;
    });
    ok &= check(completed == 42 && nextRun != firstRun && !conversion.cancelled(),
                "A fresh conversion must preserve its own exit status");
    conversion.stop();
    ok &= check(conversion.run("/bin/sh", {"-c", "exit 0"}, directory, [](unsigned int) {}) != 0,
                "Shutdown must prevent more converter processes");
    return ok;
}
}

int main(int argc, char **argv)
{
    QTemporaryDir temporary;
    if (!temporary.isValid() || !qputenv("XDG_DATA_HOME", QFile::encodeName(temporary.path())))
        return 1;
    QCoreApplication app(argc, argv);
    app.setOrganizationName(FolioIdentity::OrganisationName);
    app.setApplicationName(FolioIdentity::ApplicationName);
    const bool languageOk = languageChecks();
    const bool conversionOk = conversionChecks(temporary.path());
    return languageOk && conversionOk ? 0 : 1;
}
