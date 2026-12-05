import QtQuick 2.0
import Sailfish.Silica 1.0
import harbour.yuvomi 1.0
import "../components"
import "../js/Util.js" as Util

Page {
    id: page
    property var recipeId
    property var recipe: null
    property int servings: recipe && recipe.servings ? recipe.servings : 0
    property int imageBust: 0

    function reload() {
        // There is no single-recipe GET: read it from the list.
        Api.get("/api/v1/recipes", null, function (d) {
            var list = Util.listOf(d)
            for (var i = 0; i < list.length; i++) if (list[i].id === recipeId) {
                page.recipe = list[i]
                page.servings = list[i].servings || 0
            }
        })
    }

    // Scales a quantity text like "200 g" or "1,5 l" to the chosen servings.
    function scaled(q) {
        if (!q || !recipe || !recipe.servings || servings === recipe.servings) return q || ""
        var m = String(q).match(/^(\d+(?:[.,]\d+)?)(.*)$/)
        if (!m) return q
        var n = parseFloat(m[1].replace(",", ".")) * servings / recipe.servings
        return (Math.round(n * 100) / 100).toString() + m[2]
    }

    function toShopping() {
        var d = pageStack.push(Qt.resolvedUrl("FormDialog.qml"), {
            title: qsTr("Add to shopping list"), acceptText: qsTr("Add"),
            fields: [{ key: "listId", label: "Shopping list", type: "remoteEnum", source: "/api/v1/shopping", valueField: "id", textField: "name", required: true }]
        })
        d.accepted.connect(function () {
            var b = { listId: d.body.listId }
            var ing = recipe.ingredients || []
            if (recipe.servings && servings !== recipe.servings) {
                b.ingredientIds = ing.map(function (x) { return x.id })
                b.quantities = ing.map(function (x) { return x.quantity ? page.scaled(x.quantity) : null })
            }
            Api.post("/api/v1/recipes/" + recipeId + "/to-shopping-list", b, function (r) {
                var u = Util.unwrap(r)
                Api.info(u && u.added !== undefined ? qsTr("%n item(s) added", "", u.added) : qsTr("Added"))
            })
        })
    }

    Component.onCompleted: if (!recipe) reload()

    SilicaFlickable {
        anchors.fill: parent
        contentHeight: column.height + Theme.paddingLarge

        PullDownMenu {
            MenuItem {
                text: qsTr("Delete")
                onClicked: Remorse.popupAction(page, qsTr("Deleted"), function () {
                    Api.del("/api/v1/recipes/" + page.recipeId, null, function () { Api.notifyChanged("recipes"); pageStack.pop() })
                })
            }
            MenuItem {
                text: qsTr("Edit")
                onClicked: {
                    var d = pageStack.push(Qt.resolvedUrl("RecipeEditDialog.qml"), { recipe: page.recipe })
                    d.saved.connect(function () { page.imageBust++; page.reload(); Api.notifyChanged("recipes") })
                }
            }
            MenuItem {
                visible: page.recipe && !!page.recipe.recipe_url
                text: qsTr("Open source page")
                onClicked: Qt.openUrlExternally(page.recipe.recipe_url)
            }
            MenuItem {
                text: qsTr("Plan as a meal")
                onClicked: pageStack.push(Qt.resolvedUrl("MealEditDialog.qml"), { recipe: page.recipe })
            }
            MenuItem {
                text: qsTr("Ingredients to shopping list")
                onClicked: page.toShopping()
            }
        }

        Column {
            id: column
            width: parent.width
            visible: page.recipe !== null

            PageHeader { title: page.recipe ? page.recipe.title : "" }

            Image {
                id: photo
                width: parent.width
                height: status === Image.Ready ? width * 0.6 : 0
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                source: page.recipe ? client.absoluteUrl("/api/v1/recipes/" + page.recipeId + "/image?v=" + (page.recipe.image_version || "") + page.imageBust) : ""
            }

            Row {
                visible: page.recipe && !!page.recipe.servings
                x: Theme.horizontalPageMargin
                spacing: Theme.paddingMedium
                IconButton { icon.source: "image://theme/icon-m-remove"; enabled: page.servings > 1; onClicked: page.servings-- }
                Label {
                    anchors.verticalCenter: parent.verticalCenter
                    text: qsTr("%n serving(s)", "", page.servings)
                    color: Theme.highlightColor
                }
                IconButton { icon.source: "image://theme/icon-m-add"; enabled: page.servings < 99; onClicked: page.servings++ }
            }

            SectionHeader { text: qsTr("Ingredients"); visible: page.recipe && (page.recipe.ingredients || []).length > 0 }
            Repeater {
                model: page.recipe ? page.recipe.ingredients || [] : []
                Item {
                    width: column.width
                    height: Math.max(Theme.itemSizeExtraSmall, nameLabel.height + Theme.paddingSmall)
                    Label {
                        id: qtyLabel
                        x: Theme.horizontalPageMargin
                        width: column.width * 0.3
                        anchors.verticalCenter: parent.verticalCenter
                        text: page.scaled(modelData.quantity)
                        color: Theme.secondaryHighlightColor
                        horizontalAlignment: Text.AlignRight
                        truncationMode: TruncationMode.Fade
                    }
                    Label {
                        id: nameLabel
                        anchors { left: qtyLabel.right; leftMargin: Theme.paddingMedium; right: parent.right; rightMargin: Theme.horizontalPageMargin; verticalCenter: parent.verticalCenter }
                        text: modelData.name + (modelData.pantry_item_name ? "  ✓" : "")
                        wrapMode: Text.Wrap
                    }
                }
            }

            SectionHeader { text: qsTr("Preparation"); visible: page.recipe && !!page.recipe.notes }
            Label {
                visible: page.recipe && !!page.recipe.notes
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * x
                text: page.recipe ? page.recipe.notes || "" : ""
                wrapMode: Text.Wrap
                color: Theme.highlightColor
            }
        }
        VerticalScrollDecorator { }
    }
}
