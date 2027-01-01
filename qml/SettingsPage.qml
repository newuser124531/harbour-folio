import QtQuick 2.6
import Sailfish.Silica 1.0

Page {
    allowedOrientations: Orientation.All

    Component { id: languages; LanguagePage {} }
    Component { id: dictionaries; DictionarySettingsPage {} }

    Column {
        width: parent.width
        PageHeader { title: "Settings" }
        ToolRow {
            title: qsTranslate("OfficeFish", "Language")
            visible: typeof officeLanguage !== "undefined"
            onClicked: pageStack.push(languages)
        }
        ToolRow {
            title: "Spelling dictionaries"
            onClicked: pageStack.push(dictionaries)
        }
    }
}
