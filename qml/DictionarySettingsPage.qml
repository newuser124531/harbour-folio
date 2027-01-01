import QtQuick 2.6
import Sailfish.Silica 1.0

Page {
    id: page
    allowedOrientations: Orientation.All
    property string message
    readonly property var dictionaries: office.proofingLanguages

    Connections {
        target: office
        onNotice: if (error && page.status === PageStatus.Active) {
            page.message = message
        }
    }

    Column {
        id: heading
        width: parent.width
        PageHeader { title: "Spelling dictionaries" }
        SearchField {
            id: filter
            width: parent.width
            placeholderText: "Search"
        }
        Label {
            x: Theme.horizontalPageMargin
            width: parent.width - 2 * x
            visible: office.proofingDownloading || !!page.message
            text: office.proofingDownloading ? "Downloading…" : page.message
            color: office.proofingDownloading ? Theme.secondaryColor : Theme.errorColor
            wrapMode: Text.WordWrap
        }
    }

    SilicaListView {
        id: list
        anchors { top: heading.bottom; left: parent.left; right: parent.right; bottom: parent.bottom }
        clip: true
        model: {
            var query = filter.text.trim().toLowerCase()
            return query ? page.dictionaries.filter(function(dictionary) {
                return dictionary.label.toLowerCase().indexOf(query) >= 0
            }) : page.dictionaries
        }
        delegate: ToolRow {
            id: dictionaryRow
            width: list.width
            readonly property int languageId: modelData.id
            readonly property bool installed: modelData.installed
            readonly property bool canUpdate: modelData.update
            title: modelData.label
            detail: canUpdate ? "Update" : installed ? "Installed" : "Download"
            enabled: !office.proofingDownloading

            function download() {
                page.message = ""
                office.downloadProofing(languageId)
            }
            onClicked: {
                filter.focus = false
                if (installed)
                    actions.open(dictionaryRow)
                else
                    download()
            }

            ContextMenu {
                id: actions
                MenuItem {
                    text: dictionaryRow.canUpdate ? "Update" : "Reinstall"
                    onClicked: dictionaryRow.download()
                }
                MenuItem {
                    text: "Remove"
                    onClicked: {
                        var id = dictionaryRow.languageId
                        page.message = ""
                        removal.execute("Removing", function() { office.removeProofing(id) })
                    }
                }
            }
        }
        VerticalScrollDecorator {}
    }

    RemorsePopup { id: removal }
}
