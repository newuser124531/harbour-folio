#pragma once

#include <QString>

namespace FolioIdentity {
inline const QString ApplicationName = QStringLiteral("harbour-folio");
inline const QString OrganisationName = QStringLiteral("newuser124531");
inline const QString Service = OrganisationName + QLatin1Char('.') + ApplicationName;
inline const QString Object = QStringLiteral("/newuser124531/harbour_folio");
inline const QString Interface = QStringLiteral("org.freedesktop.Application");
inline const QString SettingsFile = QStringLiteral("interface.ini");
}
