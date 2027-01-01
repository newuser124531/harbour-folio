import QtQuick 2.6
import Sailfish.Silica 1.0

Dialog {
    id: dialog
    allowedOrientations: Orientation.All
    readonly property string fieldKind: type.currentIndex === 1 ? "checkbox" : "text"
    readonly property string fieldName: name.text.trim()
    readonly property bool fieldRequired: requiredField.checked
    canAccept: fieldName.length > 0 && fieldName.length <= 120 && !/[.\u0000-\u001f]/.test(fieldName)

    Column {
        width: parent.width
        DialogHeader { title: "Add a fillable field"; acceptText: "Place field" }
        ComboBox {
            id: type
            label: "Field type"
            menu: ContextMenu {
                MenuItem { text: "Text" }
                MenuItem { text: "Checkbox" }
            }
        }
        TextField {
            id: name
            width: parent.width
            label: "Field name"
            placeholderText: label
        }
        TextSwitch { id: requiredField; text: "Required" }
    }
}
