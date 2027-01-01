import QtQuick 2.6
import Sailfish.Silica 1.0

Page {
    id: page
    allowedOrientations: Orientation.All
    property string downloadMessage
    property bool downloadError: false

    Connections {
        target: office
        onNotice: if (page.status === PageStatus.Active) {
            page.downloadMessage = message
            page.downloadError = error
        }
    }

    SilicaFlickable {
        anchors.fill: parent
        contentHeight: column.height
        Column {
            id: column
            width: parent.width
            PageHeader { title: "Spelling and language" }
            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * x
                wrapMode: Text.WordWrap
                text: "Download dictionaries from Euro-Office. Installed dictionaries work offline. English uses British spelling."
                color: Theme.secondaryColor
            }
            SectionTitle { text: "At the cursor" }
            Repeater {
                model: (office.document.proofingWord || {}).variants || []
                delegate: ToolRow {
                    title: modelData
                    enabled: !office.busy
                    onClicked: {
                        office.edit("replaceMisspelled", [modelData])
                        pageStack.pop()
                    }
                }
            }
            ToolRow {
                title: "Ignore this word"
                visible: !!(office.document.proofingWord || {}).word
                enabled: !office.busy
                onClicked: {
                    office.edit("ignoreMisspelled", [false])
                    pageStack.pop()
                }
            }
            SectionTitle { text: "Dictionaries" }
            Label {
                visible: office.proofingDownloading || !!page.downloadMessage
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * x
                text: office.proofingDownloading ? "Downloading dictionary…" : page.downloadMessage
                color: page.downloadError ? Theme.errorColor : Theme.secondaryColor
                wrapMode: Text.WordWrap
            }
            Repeater {
                model: office.proofingLanguages
                delegate: ToolRow {
                    title: modelData.label
                    detail: !modelData.installed ? "Download" : modelData.update ? "Update available" : "Installed"
                    enabled: !office.proofingDownloading && !office.busy
                    onClicked: pageStack.push(languageActions, { pack: modelData })
                }
            }
        }
        VerticalScrollDecorator {}
    }

    Component {
        id: languageActions
        ChoicePage {
            property var pack
            title: pack.label
            choices: [{label: "Set as proofing language", value: "select"},
                      {label: pack.installed && !pack.update ? "Reinstall dictionary"
                              : pack.update ? "Update dictionary" : "Download dictionary", value: "download"}]
            choose: function(action) {
                if (action === "download")
                    office.downloadProofing(pack.id)
                else
                    office.edit("proofingLanguage", [pack.id])
            }
        }
    }
}
