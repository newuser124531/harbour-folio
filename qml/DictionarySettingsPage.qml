import QtQuick 2.6
import Sailfish.Silica 1.0

Page {
    id: page
    allowedOrientations: Orientation.All
    property int expanded: 0
    property string message
    property bool failed: false

    Connections {
        target: office
        onNotice: if (page.status === PageStatus.Active) {
            page.message = message
            page.failed = error
        }
    }

    SilicaListView {
        id: list
        anchors.fill: parent
        model: office.proofingLanguages
        header: Column {
            width: list.width
            PageHeader { title: "Spelling dictionaries" }
            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * x
                text: "Download dictionaries from Euro-Office to use offline. English uses British spelling."
                color: Theme.secondaryColor
                wrapMode: Text.WordWrap
            }
            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * x
                visible: office.proofingDownloading || !!page.message
                text: office.proofingDownloading ? "Downloading dictionary…" : page.message
                color: !office.proofingDownloading && page.failed ? Theme.errorColor : Theme.secondaryColor
                wrapMode: Text.WordWrap
            }
        }
        delegate: Column {
            width: list.width
            readonly property int languageId: modelData.id
            readonly property bool installed: modelData.installed
            readonly property bool updateAvailable: modelData.update

            ToolRow {
                title: modelData.label
                detail: updateAvailable ? "Update available" : installed ? "Installed" : ""
                selected: page.expanded === languageId
                enabled: !office.proofingDownloading
                onClicked: page.expanded = selected ? 0 : languageId
            }
            ToolRow {
                visible: page.expanded === languageId
                title: updateAvailable ? "Update dictionary" : installed ? "Re-download dictionary" : "Download dictionary"
                enabled: !office.proofingDownloading
                onClicked: {
                    page.message = ""
                    office.downloadProofing(languageId)
                }
            }
            ToolRow {
                visible: installed && page.expanded === languageId
                title: "Remove dictionary"
                enabled: !office.proofingDownloading
                onClicked: {
                    var id = languageId
                    page.message = ""
                    removal.execute("Removing dictionary", function() { office.removeProofing(id) })
                }
            }
        }
        VerticalScrollDecorator {}
    }

    RemorsePopup { id: removal }
}
