import QtQuick 2.6
import Sailfish.Silica 1.0

Item {
    id: cover
    property url documentStill
    property bool actionsAvailable: false
    signal openFile()
    signal createDocument()

    Image {
        anchors.fill: parent
        fillMode: Image.PreserveAspectFit
        source: cover.documentStill
        cache: false
    }

    CoverActionList {
        enabled: cover.actionsAvailable

        CoverAction {
            iconSource: "image://theme/icon-m-folder"
            onTriggered: cover.openFile()
        }
        CoverAction {
            iconSource: "image://theme/icon-cover-new"
            onTriggered: cover.createDocument()
        }
    }
}
