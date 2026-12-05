import QtQuick 2.0
import Sailfish.Silica 1.0
import harbour.yuvofish 1.0
import "../components"
import "../js/Util.js" as Util

// The meal plan of one week.
Page {
    id: page
    property date weekStart: Util.startOfWeek(new Date())
    property var meals: []
    property bool loading: false
    readonly property var typeOrder: ["breakfast", "lunch", "dinner", "snack"]

    ListModel { id: mealModel }

    function typeName(t) {
        return ({ breakfast: qsTr("Breakfast"), lunch: qsTr("Lunch"), dinner: qsTr("Dinner"), snack: qsTr("Snack") })[t] || t
    }

    function reload() {
        loading = true
        Api.get("/api/v1/meals", { week: Util.isoDate(weekStart) }, function (d) {
            loading = false
            page.meals = Util.listOf(d)
            mealModel.clear()
            for (var day = 0; day < 7; day++) {
                var key = Util.isoDate(Util.addDays(weekStart, day))
                var todays = page.meals.filter(function (m) { return String(m.date).substring(0, 10) === key })
                todays.sort(function (a, b) { return page.typeOrder.indexOf(a.meal_type) - page.typeOrder.indexOf(b.meal_type) })
                var section = Qt.formatDate(Util.parse(key), "dddd d MMMM")
                if (!todays.length) mealModel.append({ section: section, day: key, empty: true, raw: "{}" })
                for (var i = 0; i < todays.length; i++)
                    mealModel.append({ section: section, day: key, empty: false, raw: JSON.stringify(todays[i]) })
            }
        }, function (msg) { loading = false; Api.error(msg) })
    }

    function edit(meal, day) {
        var d = pageStack.push(Qt.resolvedUrl("MealEditDialog.qml"), { meal: meal, day: day || Util.isoDate(new Date()) })
        d.saved.connect(reload)
    }

    function toShopping(path, body) {
        var d = pageStack.push(Qt.resolvedUrl("FormDialog.qml"), {
            title: qsTr("Add to shopping list"), acceptText: qsTr("Add"),
            fields: [{ key: "listId", label: "Shopping list", type: "remoteEnum", source: "/api/v1/shopping", valueField: "id", textField: "name", required: true }]
        })
        d.accepted.connect(function () {
            var b = body || {}
            b.listId = d.body.listId
            Api.post(path, b, function (r) {
                var u = Util.unwrap(r)
                Api.info(u && u.added !== undefined ? qsTr("%n item(s) added", "", u.added) : qsTr("Added"))
            })
        })
    }

    Component.onCompleted: reload()

    SilicaListView {
        id: view
        anchors.fill: parent
        model: mealModel
        section.property: "section"
        section.delegate: SectionHeader { text: section }

        header: PageHeader {
            title: qsTr("Meal plan")
            description: Qt.formatDate(page.weekStart, Qt.DefaultLocaleShortDate) + " – " + Qt.formatDate(Util.addDays(page.weekStart, 6), Qt.DefaultLocaleShortDate)
        }

        PullDownMenu {
            busy: page.loading
            MenuItem {
                text: qsTr("Suggestions")
                onClicked: pageStack.push(Qt.resolvedUrl("DataPage.qml"), { title: qsTr("Suggestions"), path: "/api/v1/meals/suggestions" })
            }
            MenuItem {
                text: qsTr("Week to shopping list")
                onClicked: page.toShopping("/api/v1/meals/week-to-shopping-list", { week: Util.isoDate(page.weekStart) })
            }
            MenuItem { text: qsTr("Previous week"); onClicked: { page.weekStart = Util.addDays(page.weekStart, -7); page.reload() } }
            MenuItem { text: qsTr("Next week"); onClicked: { page.weekStart = Util.addDays(page.weekStart, 7); page.reload() } }
            MenuItem { text: qsTr("Plan a meal"); onClicked: page.edit(null, null) }
        }

        delegate: ListItem {
            id: li
            property var meal: JSON.parse(model.raw)
            contentHeight: model.empty ? Theme.itemSizeExtraSmall : Theme.itemSizeMedium
            menu: model.empty ? null : contextMenu
            Label {
                visible: model.empty
                anchors { left: parent.left; leftMargin: Theme.horizontalPageMargin; verticalCenter: parent.verticalCenter }
                text: qsTr("Nothing planned – tap to add")
                font.pixelSize: Theme.fontSizeExtraSmall
                color: Theme.secondaryColor
            }
            Column {
                visible: !model.empty
                anchors { left: parent.left; right: parent.right; margins: Theme.horizontalPageMargin; verticalCenter: parent.verticalCenter }
                Label {
                    width: parent.width
                    text: li.meal.title || ""
                    truncationMode: TruncationMode.Fade
                    color: li.highlighted ? Theme.highlightColor : Theme.primaryColor
                }
                Label {
                    width: parent.width
                    font.pixelSize: Theme.fontSizeExtraSmall
                    color: Theme.secondaryColor
                    text: page.typeName(li.meal.meal_type) + (li.meal.cook_name ? " · " + qsTr("cook: %1").arg(li.meal.cook_name) : "")
                          + ((li.meal.ingredients || []).length ? " · " + qsTr("%n ingredient(s)", "", li.meal.ingredients.length) : "")
                }
            }
            onClicked: {
                if (model.empty) page.edit(null, model.day)
                else if (li.meal.recipe_id) pageStack.push(Qt.resolvedUrl("RecipePage.qml"), { recipeId: li.meal.recipe_id })
                else page.edit(li.meal, model.day)
            }
            Component {
                id: contextMenu
                ContextMenu {
                    MenuItem { text: qsTr("Edit"); onClicked: page.edit(li.meal, model.day) }
                    MenuItem {
                        text: qsTr("Ingredients to shopping list")
                        onClicked: page.toShopping("/api/v1/meals/" + li.meal.id + "/to-shopping-list", {})
                    }
                    MenuItem {
                        text: qsTr("Delete")
                        onClicked: {
                            var id = li.meal.id
                            var series = !!li.meal.recurrence_template_id
                            li.remorseAction(qsTr("Deleting"), function () {
                                Api.del("/api/v1/meals/" + id + (series ? "?scope=single" : ""), null, page.reload)
                            })
                        }
                    }
                    MenuItem {
                        visible: !!li.meal.recurrence_template_id
                        text: qsTr("Delete the weekly series")
                        onClicked: {
                            var id = li.meal.id
                            li.remorseAction(qsTr("Deleting"), function () { Api.del("/api/v1/meals/" + id + "?scope=series", null, page.reload) })
                        }
                    }
                }
            }
        }
        VerticalScrollDecorator { }
    }
}
