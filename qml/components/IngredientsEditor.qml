import QtQuick 2.0
import Sailfish.Silica 1.0

// Edits a list of { name, quantity, category } rows.
Column {
    id: root
    property var ingredients: []
    width: parent ? parent.width : Screen.width

    ListModel { id: rows }

    function load(list) {
        rows.clear()
        for (var i = 0; i < (list || []).length; i++)
            rows.append({ name: list[i].name || "", quantity: list[i].quantity || "", category: list[i].category || "" })
    }
    function value() {
        var r = []
        for (var i = 0; i < rows.count; i++) {
            var it = rows.get(i)
            if (it.name.trim()) r.push({ name: it.name.trim(), quantity: it.quantity.trim() || null, category: it.category.trim() || null })
        }
        return r
    }

    Component.onCompleted: load(ingredients)

    SectionHeader { text: qsTr("Ingredients") }

    Repeater {
        model: rows
        Row {
            width: root.width
            TextField {
                width: root.width * 0.32
                placeholderText: qsTr("Quantity")
                text: model.quantity
                onTextChanged: rows.setProperty(index, "quantity", text)
            }
            TextField {
                width: root.width * 0.68 - removeButton.width
                placeholderText: qsTr("Ingredient")
                text: model.name
                onTextChanged: rows.setProperty(index, "name", text)
            }
            IconButton {
                id: removeButton
                icon.source: "image://theme/icon-m-remove"
                onClicked: rows.remove(index)
            }
        }
    }
    Row {
        width: root.width
        TextField {
            id: newQty
            width: root.width * 0.32
            placeholderText: qsTr("Quantity")
            EnterKey.iconSource: "image://theme/icon-m-enter-next"
            EnterKey.onClicked: newName.forceActiveFocus()
        }
        TextField {
            id: newName
            width: root.width * 0.68 - addButton.width
            placeholderText: qsTr("Add ingredient")
            EnterKey.iconSource: "image://theme/icon-m-add"
            EnterKey.onClicked: addButton.clicked(null)
        }
        IconButton {
            id: addButton
            icon.source: "image://theme/icon-m-add"
            enabled: newName.text.trim().length > 0
            onClicked: {
                rows.append({ name: newName.text.trim(), quantity: newQty.text.trim(), category: "" })
                newName.text = ""
                newQty.text = ""
                newQty.forceActiveFocus()
            }
        }
    }
}
