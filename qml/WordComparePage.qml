import QtQuick 2.6
import Sailfish.Silica 1.0
import Sailfish.Pickers 1.0

Page {
    id: page
    allowedOrientations: Orientation.All
    readonly property var result: (office.document.details || {}).wordComparison || null
    property bool requested: false
    property string message

    Component {
        id: picker
        FilePickerPage {
            title: "Choose the earlier document"
            onSelectedContentPropertiesChanged: {
                var path = selectedContentProperties ? selectedContentProperties.filePath : ""
                if (path) {
                    page.requested = true
                    page.message = ""
                    office.edit("compareWord", [path])
                }
            }
        }
    }

    Connections {
        target: office
        onNotice: if (page.requested && error) page.message = message
    }

    SilicaListView {
        id: list
        anchors.fill: parent
        header: Column {
            width: list.width
            PageHeader { title: "Compare document text" }
            ToolRow {
                title: "Choose the earlier version"
                enabled: !office.busy
                onClicked: pageStack.push(picker)
            }
            ToolRow {
                title: "Cancel comparison"
                visible: office.busy && office.conversionActive
                onClicked: office.cancelConversion()
            }
            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * x
                text: page.message || (office.busy ? "Comparing…" : page.requested && page.result
                    ? page.result.name + (page.result.changes.length ? "" : "\nNo text changes found")
                    : "Shows additions and removals in the text. Formatting and layout changes are excluded.")
                textFormat: Text.PlainText
                wrapMode: Text.WordWrap
                color: page.message ? Theme.errorColor : Theme.secondaryColor
            }
        }
        model: page.requested && page.result && !office.busy && !page.message ? page.result.changes : []
        delegate: Column {
            width: list.width
            spacing: Theme.paddingSmall
            SectionTitle { text: "Paragraph " + modelData.currentLine }
            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * x
                visible: modelData.hasRemoved
                text: "Removed from earlier version\n" + modelData.removed
                color: Theme.errorColor
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
            }
            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * x
                visible: modelData.hasAdded
                text: "Added in current document\n" + modelData.added
                color: Theme.highlightColor
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
            }
        }
        VerticalScrollDecorator {}
    }
}
