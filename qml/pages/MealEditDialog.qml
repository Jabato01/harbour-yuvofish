import QtQuick 2.0
import Sailfish.Silica 1.0
import harbour.yuvofish 1.0
import "../components"
import "../js/Util.js" as Util

Dialog {
    id: dialog
    property var meal: null
    property string day: Util.isoDate(new Date())
    property var recipe: null          // when planning from a recipe page
    readonly property bool isNew: !meal
    property var recipes: [{ value: null, text: qsTr("No recipe") }]
    signal saved()

    canAccept: titleField.text.trim().length > 0 && dateField.dateValue !== ""

    onAccepted: {
        var b = {
            date: dateField.dateValue,
            meal_type: typeCombo.value || "dinner",
            title: titleField.text.trim(),
            notes: notesArea.text || null,
            recipe_url: urlField.text.trim() || null,
            recipe_id: recipeCombo.value || null,
            cook_user_id: cook.memberId || null
        }
        var done = function () { Api.notifyChanged("meals"); dialog.saved() }
        if (isNew) {
            b.repeat_weekly = weekly.checked
            if (weekly.checked && untilField.dateValue) b.repeat_until = untilField.dateValue
            b.ingredients = ingredients.value()
            Api.post("/api/v1/meals", b, done)
        } else if (meal.recurrence_template_id && seriesSwitch.checked) {
            b.ingredients = ingredients.value()
            Api.put("/api/v1/meals/" + meal.id + "?scope=series", b, done)
        } else {
            Api.put("/api/v1/meals/" + meal.id + (meal.recurrence_template_id ? "?scope=single" : ""), b, done)
        }
    }

    Component.onCompleted: {
        Api.get("/api/v1/recipes", null, function (d) {
            var list = Util.listOf(d)
            var r = [{ value: null, text: qsTr("No recipe") }]
            for (var i = 0; i < list.length; i++) r.push({ value: list[i].id, text: list[i].title })
            dialog.recipes = r
            recipeCombo.value = meal ? meal.recipe_id || null : (recipe ? recipe.id : null)
        }, function () {})
    }

    SilicaFlickable {
        anchors.fill: parent
        contentHeight: column.height + Theme.paddingLarge
        Column {
            id: column
            width: parent.width
            DialogHeader {
                title: dialog.isNew ? qsTr("Plan a meal") : qsTr("Edit meal")
                acceptText: dialog.isNew ? qsTr("Create") : qsTr("Save")
            }
            DateField {
                id: dateField
                label: qsTr("Day")
                optional: false
                dateValue: dialog.meal ? String(dialog.meal.date).substring(0, 10) : dialog.day
            }
            EnumCombo {
                id: typeCombo
                label: qsTr("Meal")
                options: [
                    { value: "breakfast", text: qsTr("Breakfast") },
                    { value: "lunch", text: qsTr("Lunch") },
                    { value: "dinner", text: qsTr("Dinner") },
                    { value: "snack", text: qsTr("Snack") }
                ]
                value: dialog.meal ? dialog.meal.meal_type : "dinner"
            }
            EnumCombo {
                id: recipeCombo
                label: qsTr("Recipe")
                options: dialog.recipes
                onValueChanged: {
                    if (!value || titleField.text) return
                    for (var i = 0; i < dialog.recipes.length; i++)
                        if (dialog.recipes[i].value === value) titleField.text = dialog.recipes[i].text
                }
            }
            TextField {
                id: titleField
                width: parent.width
                label: qsTr("Dish")
                placeholderText: label
                text: dialog.meal ? dialog.meal.title : (dialog.recipe ? dialog.recipe.title : "")
            }
            MemberPicker {
                id: cook
                label: qsTr("Who cooks")
                memberId: dialog.meal ? dialog.meal.cook_user_id || null : null
            }
            TextArea {
                id: notesArea
                width: parent.width
                label: qsTr("Notes")
                placeholderText: label
                text: dialog.meal && dialog.meal.notes ? dialog.meal.notes : ""
            }
            TextField {
                id: urlField
                width: parent.width
                label: qsTr("Recipe link")
                placeholderText: label
                inputMethodHints: Qt.ImhUrlCharactersOnly | Qt.ImhNoAutoUppercase
                text: dialog.meal && dialog.meal.recipe_url ? dialog.meal.recipe_url : ""
            }
            TextSwitch {
                id: weekly
                visible: dialog.isNew
                text: qsTr("Repeat every week")
            }
            DateField {
                id: untilField
                visible: dialog.isNew && weekly.checked
                label: qsTr("Until")
            }
            TextSwitch {
                id: seriesSwitch
                visible: !dialog.isNew && !!dialog.meal.recurrence_template_id
                text: qsTr("Change the whole weekly series")
            }
            IngredientsEditor {
                id: ingredients
                visible: dialog.isNew || seriesSwitch.checked
                ingredients: dialog.meal ? dialog.meal.ingredients || [] : []
            }
        }
        VerticalScrollDecorator { }
    }
}
