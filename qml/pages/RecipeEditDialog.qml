import QtQuick 2.0
import Sailfish.Silica 1.0
import Sailfish.Pickers 1.0
import harbour.yuvofish 1.0
import "../components"
import "../js/Util.js" as Util

Dialog {
    id: dialog
    property var recipe: null
    readonly property bool isNew: !recipe
    property string imageData: ""
    property string imageName: ""
    property var mealTypes: {
        var t = recipe && recipe.meal_types
        if (!t) return ["breakfast", "lunch", "dinner", "snack"]
        return Array.isArray(t) ? t : String(t).split(",")
    }
    signal saved()

    function toggleType(t) {
        var s = mealTypes.slice()
        var i = s.indexOf(t)
        if (i >= 0) s.splice(i, 1); else s.push(t)
        mealTypes = s
    }

    canAccept: titleField.text.trim().length > 0

    onAccepted: {
        var b = {
            title: titleField.text.trim(),
            notes: notesArea.text || null,
            recipe_url: urlField.text.trim() || null,
            meal_types: mealTypes,
            servings: parseInt(servingsField.text, 10) || null,
            ingredients: ingredients.value()
        }
        if (imageData) b.image_data = imageData
        var done = function () { Api.notifyChanged("recipes"); dialog.saved() }
        if (isNew) Api.post("/api/v1/recipes", b, done)
        else Api.put("/api/v1/recipes/" + recipe.id, b, done)
    }

    SilicaFlickable {
        anchors.fill: parent
        contentHeight: column.height + Theme.paddingLarge
        Column {
            id: column
            width: parent.width
            DialogHeader {
                title: dialog.isNew ? qsTr("New recipe") : qsTr("Edit recipe")
                acceptText: dialog.isNew ? qsTr("Create") : qsTr("Save")
            }
            TextField {
                id: titleField
                width: parent.width
                label: qsTr("Title")
                placeholderText: label
                text: dialog.recipe ? dialog.recipe.title : ""
            }
            TextField {
                id: servingsField
                width: parent.width
                label: qsTr("Servings")
                placeholderText: label
                inputMethodHints: Qt.ImhDigitsOnly
                text: dialog.recipe && dialog.recipe.servings ? String(dialog.recipe.servings) : ""
            }
            TextField {
                id: urlField
                width: parent.width
                label: qsTr("Source link")
                placeholderText: label
                inputMethodHints: Qt.ImhUrlCharactersOnly | Qt.ImhNoAutoUppercase
                text: dialog.recipe && dialog.recipe.recipe_url ? dialog.recipe.recipe_url : ""
            }
            ValueButton {
                label: qsTr("Picture")
                value: dialog.imageName || (dialog.isNew ? qsTr("None") : qsTr("Keep current"))
                onClicked: {
                    var picker = pageStack.push("Sailfish.Pickers.ImagePickerPage")
                    picker.selectedContentPropertiesChanged.connect(function () {
                        dialog.imageName = picker.selectedContentProperties.fileName
                        dialog.imageData = client.fileToDataUrl(picker.selectedContentProperties.filePath)
                    })
                }
            }
            SectionHeader { text: qsTr("Suits") }
            Repeater {
                model: [
                    { value: "breakfast", text: qsTr("Breakfast") },
                    { value: "lunch", text: qsTr("Lunch") },
                    { value: "dinner", text: qsTr("Dinner") },
                    { value: "snack", text: qsTr("Snack") }
                ]
                TextSwitch {
                    text: modelData.text
                    checked: dialog.mealTypes.indexOf(modelData.value) >= 0
                    automaticCheck: false
                    onClicked: dialog.toggleType(modelData.value)
                }
            }
            IngredientsEditor {
                id: ingredients
                ingredients: dialog.recipe ? dialog.recipe.ingredients || [] : []
            }
            SectionHeader { text: qsTr("Preparation") }
            TextArea {
                id: notesArea
                width: parent.width
                placeholderText: qsTr("Steps, tips, notes")
                text: dialog.recipe && dialog.recipe.notes ? dialog.recipe.notes : ""
            }
        }
        VerticalScrollDecorator { }
    }
}
