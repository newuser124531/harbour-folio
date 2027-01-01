import QtQuick 2.6
import Sailfish.Silica 1.0

Page {
    id: page
    allowedOrientations: Orientation.All
    readonly property var installed: office.proofingLanguages.filter(function(pack) { return pack.installed })
    readonly property var word: office.document.proofingWord || ({})

    SilicaFlickable {
        anchors.fill: parent
        contentHeight: column.height
        Column {
            id: column
            width: parent.width
            PageHeader { title: "Spelling and language" }
            SectionTitle { text: "At the cursor"; visible: !!page.word.word }
            Repeater {
                model: page.word.variants || []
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
                visible: !!page.word.word
                enabled: !office.busy
                onClicked: {
                    office.edit("ignoreMisspelled", [false])
                    pageStack.pop()
                }
            }
            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * x
                visible: page.installed.length === 0
                text: "Install dictionaries under Settings on the Folio home screen."
                color: Theme.secondaryColor
                wrapMode: Text.WordWrap
            }
            SectionTitle {
                visible: page.installed.length > 0
                text: office.document.selection && office.document.selection.length
                    ? "Language for selected text" : "Document proofing language"
            }
            Repeater {
                model: page.installed
                delegate: ToolRow {
                    title: modelData.label
                    enabled: !office.busy
                    onClicked: {
                        office.edit("proofingLanguage", [modelData.id])
                        pageStack.pop()
                    }
                }
            }
        }
        VerticalScrollDecorator {}
    }
}
