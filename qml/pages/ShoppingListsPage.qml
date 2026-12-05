import QtQuick 2.0
import Sailfish.Silica 1.0
import harbour.yuvofish 1.0
import "../components"
import "../js/Util.js" as Util

Page {
    id: page
    property var lists: []
    property bool loading: false

    function reload() {
        loading = true
        Api.get("/api/v1/shopping", null, function (d) {
            loading = false
            page.lists = Util.listOf(d)
        }, function (msg) { loading = false; Api.error(msg) })
    }

    function askName(title, initial, done) {
        var d = pageStack.push(Qt.resolvedUrl("FormDialog.qml"), {
            title: title, isNew: !initial,
            fields: [{ key: "name", label: "Name", type: "text", required: true }],
            values: { name: initial || "" }
        })
        d.accepted.connect(function () { done(d.body.name) })
    }

    Component.onCompleted: reload()
    onStatusChanged: if (status === PageStatus.Active && lists.length) reload()

    SilicaListView {
        id: view
        anchors.fill: parent
        model: page.lists
        header: PageHeader { title: qsTr("Shopping lists") }

        PullDownMenu {
            busy: page.loading
            MenuItem {
                text: qsTr("Shops")
                onClicked: pageStack.push(Qt.resolvedUrl("CollectionPage.qml"), { collectionKey: "shoppingStores" })
            }
            MenuItem {
                text: qsTr("Categories")
                onClicked: pageStack.push(Qt.resolvedUrl("CollectionPage.qml"), { collectionKey: "shoppingCategories" })
            }
            MenuItem {
                text: qsTr("New list")
                onClicked: page.askName(qsTr("New list"), "", function (name) {
                    Api.post("/api/v1/shopping", { name: name }, page.reload)
                })
            }
        }

        delegate: ListItem {
            id: li
            property var list: modelData
            contentHeight: Theme.itemSizeMedium
            Label {
                anchors { left: parent.left; leftMargin: Theme.horizontalPageMargin; right: count.left; rightMargin: Theme.paddingMedium; verticalCenter: parent.verticalCenter }
                text: li.list.name
                truncationMode: TruncationMode.Fade
                color: li.highlighted ? Theme.highlightColor : Theme.primaryColor
            }
            Label {
                id: count
                anchors { right: parent.right; rightMargin: Theme.horizontalPageMargin; verticalCenter: parent.verticalCenter }
                text: li.list.item_total !== undefined ? (li.list.item_total - li.list.item_checked) + " / " + li.list.item_total : ""
                color: Theme.secondaryColor
                font.pixelSize: Theme.fontSizeSmall
            }
            onClicked: pageStack.push(Qt.resolvedUrl("ShoppingListPage.qml"), { listId: li.list.id, listName: li.list.name })
            menu: ContextMenu {
                MenuItem {
                    text: qsTr("Rename")
                    onClicked: page.askName(qsTr("Rename list"), li.list.name, function (name) {
                        Api.put("/api/v1/shopping/" + li.list.id, { name: name }, page.reload)
                    })
                }
                MenuItem {
                    text: qsTr("Duplicate")
                    onClicked: Api.post("/api/v1/shopping/" + li.list.id + "/duplicate",
                                        { name: li.list.name + " (2)", keepQuantities: true, keepNotes: true, resetChecked: true }, page.reload)
                }
                MenuItem {
                    text: qsTr("Delete")
                    onClicked: li.remorseAction(qsTr("Deleting"), function () { Api.del("/api/v1/shopping/" + li.list.id, null, page.reload) })
                }
            }
        }
        ViewPlaceholder {
            enabled: !page.loading && page.lists.length === 0
            text: qsTr("No shopping lists")
            hintText: qsTr("Pull down to add one")
        }
        VerticalScrollDecorator { }
    }
}
