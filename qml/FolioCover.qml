import QtQuick 2.6
import Sailfish.Silica 1.0

Item {
    id: cover
    property url documentStill
    readonly property bool showingDocument: still.status === Image.Ready
    readonly property real iconInset: Math.min(Theme.paddingMedium, width / 10, height / 10)

    Image {
        id: still
        anchors.fill: parent
        fillMode: Image.PreserveAspectFit
        source: cover.documentStill
        cache: false
    }

    Image {
        width: Math.min(cover.width, cover.height) * (cover.showingDocument ? 0.22 : 0.42)
        height: width
        x: cover.showingDocument ? cover.width - width - cover.iconInset : (cover.width - width) / 2
        y: cover.showingDocument ? cover.iconInset : (cover.height - height) / 2
        fillMode: Image.PreserveAspectFit
        sourceSize: Qt.size(Math.max(1, Math.round(width)), Math.max(1, Math.round(height)))
        source: "../harbour-folio.svg"
    }
}
