import QtQuick 2.0
import Sailfish.Silica 1.0
import harbour.yuvomi 1.0
import "../components"
import "../js/Util.js" as Util

Page {
    id: page
    property var recipes: []
    property string filter: ""
    property bool loading: false

    readonly property var shown: {
        if (!filter) return recipes
        var f = filter.toLowerCase()
        return recipes.filter(function (r) {
            if (String(r.title).toLowerCase().indexOf(f) >= 0) return true
            var ing = r.ingredients || []
            for (var i = 0; i < ing.length; i++) if (String(ing[i].name).toLowerCase().indexOf(f) >= 0) return true
            return false
        })
    }

    function reload() {
        loading = true
        Api.get("/api/v1/recipes", null, function (d) {
            loading = false
            var list = Util.listOf(d)
            list.sort(function (a, b) { return String(a.title).localeCompare(String(b.title)) })
            page.recipes = list
        }, function (msg) { loading = false; Api.error(msg) })
    }

    Component.onCompleted: reload()
    Connections { target: Api; onDataChanged: if (area === "recipes") page.reload() }

    SilicaListView {
        id: view
        anchors.fill: parent
        model: page.shown

        header: Column {
            width: view.width
            PageHeader { title: qsTr("Recipes") }
            SearchField {
                width: parent.width
                placeholderText: qsTr("Search by name or ingredient")
                onTextChanged: page.filter = text
            }
        }

        PullDownMenu {
            busy: page.loading
            MenuItem {
                text: qsTr("Recipe providers")
                onClicked: pageStack.push(Qt.resolvedUrl("DataPage.qml"), { title: qsTr("Recipe providers"), path: "/api/v1/recipe-providers" })
            }
            MenuItem {
                text: qsTr("New recipe")
                onClicked: {
                    var d = pageStack.push(Qt.resolvedUrl("RecipeEditDialog.qml"))
                    d.saved.connect(page.reload)
                }
            }
        }

        delegate: ListItem {
            id: li
            property var recipe: modelData
            contentHeight: Theme.itemSizeLarge
            Image {
                id: thumb
                anchors { left: parent.left; leftMargin: Theme.horizontalPageMargin; verticalCenter: parent.verticalCenter }
                width: Theme.itemSizeMedium
                height: width
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                sourceSize.width: width
                sourceSize.height: height
                source: li.recipe.has_image || li.recipe.image_version || li.recipe.has_own_image
                        ? client.absoluteUrl("/api/v1/recipes/" + li.recipe.id + "/image" + (li.recipe.image_version ? "?v=" + li.recipe.image_version : ""))
                        : ""
                Rectangle {
                    anchors.fill: parent
                    visible: thumb.status !== Image.Ready
                    color: Theme.rgba(Theme.highlightBackgroundColor, 0.2)
                    Image { anchors.centerIn: parent; source: "image://theme/icon-m-note" }
                }
            }
            Column {
                anchors { left: thumb.right; leftMargin: Theme.paddingMedium; right: parent.right; rightMargin: Theme.horizontalPageMargin; verticalCenter: parent.verticalCenter }
                Label {
                    width: parent.width
                    text: li.recipe.title
                    truncationMode: TruncationMode.Fade
                    color: li.highlighted ? Theme.highlightColor : Theme.primaryColor
                }
                Label {
                    width: parent.width
                    font.pixelSize: Theme.fontSizeExtraSmall
                    color: Theme.secondaryColor
                    truncationMode: TruncationMode.Fade
                    text: qsTr("%n ingredient(s)", "", (li.recipe.ingredients || []).length)
                          + (li.recipe.servings ? " · " + qsTr("%n serving(s)", "", li.recipe.servings) : "")
                }
            }
            onClicked: pageStack.push(Qt.resolvedUrl("RecipePage.qml"), { recipeId: li.recipe.id, recipe: li.recipe })
        }
        ViewPlaceholder {
            enabled: !page.loading && page.shown.length === 0
            text: page.filter ? qsTr("No matching recipes") : qsTr("No recipes yet")
            hintText: page.filter ? "" : qsTr("Pull down to add one")
        }
        VerticalScrollDecorator { }
    }
}
