import QtQuick 2.6
import Sailfish.Silica 1.0

Column {
    id: actions
    property bool editing
    property bool ready
    property bool canSave
    property bool source
    property bool pdf
    property bool showFormatting
    property bool formatting
    property bool canSelectObjects
    property bool canDelete
    property bool canCopy
    property bool canPaste
    property bool canShowPasteOptions
    property bool selecting
    property string saveText: qsTranslate("OfficeFish", "Save")
    property var format: ({})
    property string documentKey
    property bool updatingFormat
    property bool canUndo
    property bool canRedo
    readonly property real toolbarGlyphSize: Math.max(0, Math.floor(Math.min(
        Theme.iconSizeMedium, quick.buttonWidth - Theme.paddingSmall / 2,
        command.clipboardButtonWidth - Theme.paddingSmall / 2)))
    readonly property real currentPointSize: {
        var size = Number(format && format.FontSize)
        return isFinite(size) && size > 0 ? size : 0
    }
    property real lastPointSize: 0

    // Retain the value during an in-flight refresh, then show the new selection's format.
    function rememberPointSize() {
        if (currentPointSize || !updatingFormat)
            lastPointSize = currentPointSize
    }

    onCurrentPointSizeChanged: rememberPointSize()
    onUpdatingFormatChanged: rememberPointSize()
    onDocumentKeyChanged: lastPointSize = 0

    signal deleteSelection()
    signal copySelection()
    signal pasteSelection()
    signal showPasteOptions()
    signal edit()
    signal save()
    signal tools()
    signal showFormat()
    signal showComments()
    signal change(string command, bool value)
    signal pickSize()
    signal toggleSelection()
    signal undo()
    signal redo()

    Rectangle {
        width: parent.width
        height: 1
        color: Theme.rgba(Theme.primaryColor, 0.15)
    }

    CompactButton {
        objectName: "editDocument"
        width: parent.width
        height: visible ? Theme.itemSizeSmall : 0
        visible: !actions.editing
        labelSize: Theme.fontSizeMedium
        text: qsTranslate("OfficeFish", "Edit")
        primary: true
        enabled: actions.ready
        onClicked: actions.edit()
    }

    Row {
        id: quick
        width: parent.width
        visible: actions.editing
        height: visible ? Theme.itemSizeExtraSmall : 0
        readonly property int iconCount: 3 + (actions.canSelectObjects ? 1 : 0) + (actions.showFormatting ? 3 : 0)
        readonly property real buttonWidth: (width - sizeButton.width) / iconCount

        FolioIconButton {
            objectName: "selectObject"
            width: quick.buttonWidth
            height: quick.height
            preferredGlyphSize: actions.toolbarGlyphSize
            themeIcon: "icon-m-gesture"
            themeGlyphScale: 0.95
            visible: actions.canSelectObjects
            glyph: "select"
            fallbackText: "Select"
            Accessible.name: actions.selecting ? "Leave object selection" : "Select objects"
            enabled: actions.ready
            primary: actions.selecting
            onClicked: actions.toggleSelection()
        }
        Repeater {
            model: actions.showFormatting ? [{label:"B", name:"Bold", command:"setBold"},
                {label:"I", name:"Italic", command:"setItalic"},
                {label:"U", name:"Underline", command:"setUnderline"}] : []
            delegate: CompactButton {
                width: quick.buttonWidth
                height: quick.height
                text: modelData.label
                Accessible.name: modelData.name
                primary: !!actions.format[modelData.name]
                bold: index === 0
                italic: index === 1
                underline: index === 2
                enabled: actions.ready && actions.formatting
                onClicked: actions.change(modelData.command, !primary)
            }
        }
        CompactButton {
            id: sizeButton
            objectName: "quickFontSize"
            readonly property real displayedPointSize: actions.currentPointSize
                || (actions.updatingFormat ? actions.lastPointSize : 0)
            readonly property string pointSizeText: displayedPointSize > 0
                ? Math.round(displayedPointSize * 10) / 10 + " pt" : "Size"
            width: visible ? quick.width * 0.23 : 0
            height: quick.height
            visible: actions.showFormatting
            enabled: actions.ready && actions.formatting
            Accessible.name: displayedPointSize > 0 ? "Font size, " + pointSizeText : "Font size"
            onClicked: actions.pickSize()

            Text {
                objectName: "pointSizeLabel"
                anchors.centerIn: parent
                width: Math.max(0, parent.width - Theme.paddingSmall)
                horizontalAlignment: Text.AlignHCenter
                text: sizeButton.pointSizeText + " ▾"
                textFormat: Text.PlainText
                color: sizeButton.highlighted ? Theme.highlightColor : Theme.primaryColor
                font.pixelSize: Theme.fontSizeExtraSmall
                minimumPixelSize: Math.max(1, Math.floor(font.pixelSize * 0.75))
                fontSizeMode: Text.HorizontalFit
            }
        }
        FolioIconButton {
            objectName: "undoEditorChange"
            width: quick.buttonWidth
            height: quick.height
            preferredGlyphSize: actions.toolbarGlyphSize
            themeIcon: "icon-m-rotate-left"
            themeGlyphScale: 0.94
            glyph: "undo"
            fallbackText: "Undo"
            Accessible.name: "Undo"
            enabled: actions.ready && actions.canUndo
            onClicked: actions.undo()
        }
        FolioIconButton {
            objectName: "deleteEditorSelection"
            width: quick.buttonWidth
            height: quick.height
            preferredGlyphSize: actions.toolbarGlyphSize
            themeIcon: "icon-m-delete"
            glyph: "delete"
            fallbackText: "Delete"
            Accessible.name: "Delete selection"
            enabled: actions.ready && actions.canDelete
            onClicked: actions.deleteSelection()
        }
        FolioIconButton {
            objectName: "redoEditorChange"
            width: quick.buttonWidth
            height: quick.height
            preferredGlyphSize: actions.toolbarGlyphSize
            themeIcon: "icon-m-rotate-right"
            themeGlyphScale: 0.94
            glyph: "redo"
            fallbackText: "Redo"
            Accessible.name: "Redo"
            enabled: actions.ready && actions.canRedo
            onClicked: actions.redo()
        }
    }

    Row {
        id: command
        width: parent.width
        visible: actions.editing
        height: visible ? Theme.itemSizeSmall : 0
        readonly property real clipboardButtonWidth: Math.min(Theme.itemSizeExtraSmall, Math.max(0, Math.floor((width - 2) / 7)))
        readonly property real commandButtonsWidth: Math.max(0, width - 3 * clipboardButtonWidth - 2)

        CompactButton {
            id: toolsButton
            objectName: "openTools"
            keepTouch: true
            width: Math.floor(command.commandButtonsWidth / 2)
            height: parent.height
            text: qsTranslate("OfficeFish", "Tools")
            enabled: actions.ready
            onClicked: actions.tools()
        }
        CompactButton {
            objectName: "openFormat"
            keepTouch: true
            width: command.commandButtonsWidth - toolsButton.width
            height: parent.height
            text: actions.source ? actions.saveText : actions.pdf ? "Comments" : qsTranslate("OfficeFish", "Format")
            enabled: actions.source ? actions.canSave : actions.pdf ? actions.ready : actions.ready && actions.formatting
            onClicked: {
                if (actions.source) actions.save()
                else if (actions.pdf) actions.showComments()
                else actions.showFormat()
            }
        }

        Rectangle {
            width: 1
            height: Math.max(0, command.height - 2 * Theme.paddingSmall)
            anchors.verticalCenter: parent.verticalCenter
            color: Theme.rgba(Theme.primaryColor, 0.15)
        }
        FolioIconButton {
            objectName: "quickCopy"
            width: command.clipboardButtonWidth
            height: command.height
            preferredGlyphSize: actions.toolbarGlyphSize
            themeIcon: "icon-m-clipboard"
            // Match the painted bounds of the theme assets, including their transparent margins.
            themeGlyphScale: 1.19
            glyph: "copy"
            Accessible.name: qsTranslate("OfficeFish", "Copy")
            fallbackText: Accessible.name
            enabled: actions.ready && actions.canCopy
            keepTouch: true
            onClicked: actions.copySelection()
        }
        FolioIconButton {
            objectName: "quickPaste"
            width: command.clipboardButtonWidth
            height: command.height
            preferredGlyphSize: actions.toolbarGlyphSize
            themeGlyphScale: 0.92
            themeIcon: "icon-m-company"
            glyph: "paste"
            Accessible.name: qsTranslate("OfficeFish", "Paste")
            fallbackText: Accessible.name
            enabled: actions.ready && actions.canPaste
            keepTouch: true
            onClicked: actions.pasteSelection()
        }
        Rectangle {
            width: 1
            height: Math.max(0, command.height - 2 * Theme.paddingSmall)
            anchors.verticalCenter: parent.verticalCenter
            color: Theme.rgba(Theme.primaryColor, 0.15)
        }
        FolioIconButton {
            objectName: "quickPasteOptions"
            width: command.clipboardButtonWidth
            height: command.height
            themeIcon: "icon-s-down"
            glyph: "down"
            Accessible.name: qsTranslate("OfficeFish", "Paste options")
            fallbackText: "▾"
            enabled: actions.ready && actions.canShowPasteOptions
            keepTouch: true
            onClicked: actions.showPasteOptions()
        }
    }
}
