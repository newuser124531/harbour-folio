import QtQuick 2.6
import Sailfish.Silica 1.0
import Sailfish.Pickers 1.0

Page {
    id: page
    allowedOrientations: Orientation.All
    property string mode: "merge"
    readonly property bool redact: mode === "redact"
    readonly property bool extract: mode === "extract"
    readonly property bool merge: mode === "merge"
    property var items: []
    property string folder: office.defaultFolder()
    property string message
    property bool exporting: false

    Connections {
        target: office
        onNotice: if (page.status === PageStatus.Active && error) page.message = message
        onFileExported: if (page.status === PageStatus.Active && page.exporting) pageStack.pop()
        onOperationCompleted: page.exporting = page.exporting && !error
    }

    Component {
        id: files
        FilePickerPage {
            title: "Choose a PDF to append"
            onSelectedContentPropertiesChanged: {
                var path = selectedContentProperties ? selectedContentProperties.filePath : ""
                if (path)
                    page.items = page.items.concat([path])
            }
        }
    }
    Component { id: folders; FolderPage { onSelected: page.folder = path } }

    SilicaFlickable {
        anchors.fill: parent
        contentHeight: fields.height
        Column {
            id: fields
            width: parent.width
            PageHeader { title: page.redact ? "Export redacted PDF" : page.extract ? "Extract PDF pages" : "Merge PDFs" }
            Label {
                width: parent.width - 2 * Theme.horizontalPageMargin
                x: Theme.horizontalPageMargin
                wrapMode: Text.WordWrap
                color: Theme.secondaryColor
                text: page.redact
                    ? "The marked areas will be permanently blacked out in a new image-only PDF. The original stays available. Text search, links and interactive fields are lost in the copy."
                    : page.extract ? "Save a new PDF containing the selected page range."
                                   : "The open document comes first. Add the remaining PDFs in the order you want them."
            }
            Repeater {
                model: page.merge ? page.items : []
                delegate: ToolRow {
                    title: String(modelData).split("/").pop()
                    detail: "Remove"
                    enabled: !office.busy
                    onClicked: {
                        var remaining = page.items.slice()
                        remaining.splice(index, 1)
                        page.items = remaining
                    }
                }
            }
            ToolRow {
                title: "Add PDF"
                visible: page.merge
                enabled: !office.busy
                onClicked: pageStack.push(files)
            }
            Row {
                width: parent.width
                visible: page.extract
                TextField {
                    id: firstPage
                    width: parent.width / 2
                    label: "First page"
                    text: String((office.document.page || 0) + 1)
                    inputMethodHints: Qt.ImhDigitsOnly
                    validator: IntValidator { bottom: 1; top: office.document.pageCount || 1 }
                }
                TextField {
                    id: lastPage
                    width: parent.width / 2
                    label: "Last page"
                    text: firstPage.text
                    inputMethodHints: Qt.ImhDigitsOnly
                    validator: IntValidator { bottom: 1; top: office.document.pageCount || 1 }
                }
            }
            TextField {
                id: filename
                width: parent.width
                label: "Filename"
                text: String(office.document.name || "Document").replace(/\.pdf$/i, "")
                      + (page.redact ? "-redacted.pdf" : page.extract ? "-pages.pdf" : "-merged.pdf")
                inputMethodHints: Qt.ImhNoAutoUppercase | Qt.ImhNoPredictiveText
            }
            ToolRow {
                title: "Folder"
                detail: page.folder
                enabled: !office.busy
                onClicked: pageStack.push(folders, {folder: page.folder})
            }
            Label {
                visible: !!page.message
                width: parent.width - 2 * Theme.horizontalPageMargin
                x: Theme.horizontalPageMargin
                text: page.message
                wrapMode: Text.Wrap
                textFormat: Text.PlainText
                color: Theme.errorColor
            }
            Button {
                anchors.horizontalCenter: parent.horizontalCenter
                text: page.redact ? "Save redacted copy" : page.extract ? "Save extracted pages" : "Save merged PDF"
                enabled: !office.busy && /\.pdf$/i.test(filename.text.trim()) && (page.extract
                    ? firstPage.acceptableInput && lastPage.acceptableInput && Number(firstPage.text) <= Number(lastPage.text)
                    : page.items.length > 0)
                onClicked: page.exporting = office.exportPdfCopy(page.folder, filename.text,
                    page.extract ? [Number(firstPage.text), Number(lastPage.text)] : page.items, page.mode)
            }
            Button {
                anchors.horizontalCenter: parent.horizontalCenter
                visible: office.busy && office.conversionActive
                text: "Cancel export"
                onClicked: office.cancelConversion()
            }
        }
        VerticalScrollDecorator {}
    }
}
