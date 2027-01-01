import QtQuick 2.6
import Sailfish.Silica 1.0

CompactButton {
    id: button
    property string glyph
    property string themeIcon
    property string fallbackText
    property real preferredGlyphSize: Math.round(Theme.itemSizeExtraSmall * 0.53)
    property real themeGlyphScale: 1
    readonly property real glyphSize: Math.max(0, Math.min(
        preferredGlyphSize, width, height))

    Icon {
        id: themeImage
        objectName: "themeGlyph"
        anchors.centerIn: parent
        width: Math.min(button.glyphSize * button.themeGlyphScale, button.width, button.height)
        height: width
        sourceSize: Qt.size(width, height)
        source: button.themeIcon ? "image://theme/" + button.themeIcon : ""
        visible: status === Image.Ready
        color: button.labelColour
    }

    Icon {
        id: bundledImage
        objectName: "bundledGlyph"
        anchors.centerIn: parent
        width: button.glyphSize
        height: width
        sourceSize: Qt.size(width, height)
        source: button.glyph ? "icons/" + button.glyph + ".svg" : ""
        // Keep the local icon ready during a theme change or a provider failure.
        visible: themeImage.status !== Image.Ready && status === Image.Ready
        color: button.labelColour
    }

    Label {
        objectName: "iconFallbackText"
        anchors.centerIn: parent
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        visible: themeImage.status !== Image.Ready && bundledImage.status !== Image.Ready
        text: button.fallbackText
        textFormat: Text.PlainText
        font.pixelSize: Theme.fontSizeExtraSmall
        color: button.labelColour
        elide: Text.ElideRight
    }
}
