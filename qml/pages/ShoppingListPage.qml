import QtQuick 2.0
import Sailfish.Silica 1.0
import harbour.yuvofish 1.0
import "../components"
import "../js/Util.js" as Util

// The items of one shopping list, grouped by category; tap to tick off.
Page {
    id: page
    property var listId
    property string listName: ""
    property var items: []
    property var categories: []
    property bool hideChecked: client.value("shopping/hideChecked", false) === true || client.value("shopping/hideChecked", false) === "true"
    property bool loading: false

    ListModel { id: itemsModel }

    function categoryOrder(name) {
        for (var i = 0; i < categories.length; i++) if (categories[i].name === name) return i
        return 999
    }

    function rebuild() {
        var sorted = items.slice().filter(function (it) { return !(page.hideChecked && Util.truthy(it.is_checked)) })
        sorted.sort(function (a, b) {
            var ca = Util.truthy(a.is_checked) ? 1 : 0, cb = Util.truthy(b.is_checked) ? 1 : 0
            if (ca !== cb) return ca - cb
            var oa = categoryOrder(a.category), ob = categoryOrder(b.category)
            if (oa !== ob) return oa - ob
            return (a.sort_order || 0) - (b.sort_order || 0)
        })
        itemsModel.clear()
        for (var i = 0; i < sorted.length; i++) {
            var it = sorted[i]
            itemsModel.append({
                itemId: it.id, name: it.name, quantity: it.quantity || "", notes: it.notes || "",
                category: Util.truthy(it.is_checked) ? qsTr("In the basket") : (it.category || qsTr("Other")),
                checked: Util.truthy(it.is_checked), price: it.price_cents || 0, raw: JSON.stringify(it)
            })
        }
    }

    function reload() {
        loading = true
        Api.get("/api/v1/shopping/" + listId + "/items", null, function (d) {
            loading = false
            page.items = d && d.data ? d.data : Util.listOf(d)
            page.categories = d && d.categories ? d.categories : []
            if (d && d.list && d.list.name) page.listName = d.list.name
            rebuild()
        }, function (msg) { loading = false; Api.error(msg) })
    }

    function toggle(id, checked) {
        // Optimistic: flip it locally first, the server answer follows.
        for (var i = 0; i < items.length; i++) if (items[i].id === id) items[i].is_checked = checked ? 1 : 0
        rebuild()
        Api.patch("/api/v1/shopping/items/" + id, { is_checked: checked ? 1 : 0 }, function () {}, function (msg) { Api.error(msg); reload() })
    }

    function addQuick(text) {
        var t = text.trim()
        if (!t) return
        // "2 kg flour" → quantity "2 kg", name "flour".
        var m = t.match(/^(\d+[\d.,]*\s*(?:kg|g|l|ml|x|pcs|pc|st|uds?|ud)?)\s+(.+)$/i)
        var body = m ? { name: m[2], quantity: m[1] } : { name: t }
        Api.post("/api/v1/shopping/" + listId + "/items", body, reload)
    }

    function editItem(it) {
        // price_cents arrives in cents; the form shows units.
        var values = Util.clone(it)
        if (values.price_cents) values.price_cents = values.price_cents / 100
        var d = pageStack.push(Qt.resolvedUrl("FormDialog.qml"), {
            title: it.name, isNew: false, values: values,
            fields: [
                { key: "name", label: "Name", type: "text", required: true },
                { key: "quantity", label: "Quantity", type: "text" },
                { key: "category", label: "Category", type: "remoteEnum", source: "/api/v1/shopping/categories", valueField: "name", textField: "name" },
                { key: "notes", label: "Notes", type: "multiline" },
                { key: "url", label: "Link", type: "url" },
                { key: "price_cents", label: "Price", type: "cents" },
                { key: "store_id", label: "Shop", type: "remoteEnum", source: "/api/v1/shopping/stores", valueField: "id", textField: "name" },
                { key: "list_id", label: "Move to list", type: "remoteEnum", source: "/api/v1/shopping", valueField: "id", textField: "name" }
            ]
        })
        d.accepted.connect(function () { Api.patch("/api/v1/shopping/items/" + it.id, d.body, reload) })
    }

    Component.onCompleted: reload()

    Timer {
        // Pick up changes made elsewhere (the household shops together).
        interval: 20000
        repeat: true
        running: page.status === PageStatus.Active && Qt.application.active
        onTriggered: page.reload()
    }

    SilicaListView {
        id: view
        anchors.fill: parent
        model: itemsModel

        header: Column {
            width: view.width
            PageHeader { title: page.listName }
            TextField {
                id: quickAdd
                width: parent.width
                placeholderText: qsTr("Add an item, e.g. \"2 kg flour\"")
                label: qsTr("New item")
                EnterKey.iconSource: "image://theme/icon-m-add"
                EnterKey.onClicked: { page.addQuick(text); text = "" }
            }
        }

        section.property: "category"
        section.delegate: SectionHeader { text: Api.seedLabel(section) }

        PullDownMenu {
            busy: page.loading
            MenuItem {
                text: qsTr("E-mail the list")
                onClicked: {
                    var d = pageStack.push(Qt.resolvedUrl("FormDialog.qml"), {
                        title: qsTr("E-mail the list"), acceptText: qsTr("Send"),
                        fields: [{ key: "userId", label: "Recipient", type: "remoteEnum", source: "/api/v1/shopping/send-recipients", valueField: "id", textField: "display_name", required: true }]
                    })
                    d.accepted.connect(function () {
                        Api.post("/api/v1/shopping/" + page.listId + "/send", { userId: d.body.userId }, function () { Api.info(qsTr("Sent")) })
                    })
                }
            }
            MenuItem {
                text: qsTr("Add from meal plan")
                onClicked: {
                    var start = Util.startOfWeek(new Date())
                    Api.post("/api/v1/shopping/" + page.listId + "/import-meal-plan",
                             { from: Util.isoDate(start), to: Util.isoDate(Util.addDays(start, 6)) }, function (d) {
                        var u = Util.unwrap(d)
                        if (u && u.added !== undefined) Api.info(qsTr("%n item(s) added", "", u.added))
                        page.reload()
                    })
                }
            }
            MenuItem {
                text: qsTr("Add low pantry stock")
                onClicked: Api.post("/api/v1/shopping/" + page.listId + "/import-pantry", {}, page.reload)
            }
            MenuItem {
                text: qsTr("Remove items in the basket")
                onClicked: Remorse.popupAction(page, qsTr("Removing"), function () {
                    Api.del("/api/v1/shopping/" + page.listId + "/items/checked", null, page.reload)
                })
            }
            MenuItem {
                text: page.hideChecked ? qsTr("Show items in the basket") : qsTr("Hide items in the basket")
                onClicked: { page.hideChecked = !page.hideChecked; client.setValue("shopping/hideChecked", page.hideChecked); page.rebuild() }
            }
        }

        delegate: ListItem {
            id: li
            contentHeight: Math.max(Theme.itemSizeSmall, col.height + 2 * Theme.paddingSmall)
            onClicked: page.toggle(model.itemId, !model.checked)
            Image {
                id: box
                anchors { left: parent.left; leftMargin: Theme.horizontalPageMargin; verticalCenter: parent.verticalCenter }
                source: model.checked ? "image://theme/icon-m-certificates" : "image://theme/icon-m-tabs"
                opacity: model.checked ? 0.5 : 1
                width: Theme.iconSizeSmallPlus; height: width
            }
            Column {
                id: col
                anchors { left: box.right; leftMargin: Theme.paddingMedium; right: parent.right; rightMargin: Theme.horizontalPageMargin; verticalCenter: parent.verticalCenter }
                Label {
                    width: parent.width
                    text: model.name + (model.quantity ? "  ·  " + model.quantity : "")
                    font.strikeout: model.checked
                    color: model.checked ? Theme.secondaryColor : (li.highlighted ? Theme.highlightColor : Theme.primaryColor)
                    truncationMode: TruncationMode.Fade
                }
                Label {
                    width: parent.width
                    visible: text !== ""
                    text: model.notes + (model.price ? (model.notes ? " · " : "") + Util.formatMoney(model.price, Api.currency) : "")
                    font.pixelSize: Theme.fontSizeExtraSmall
                    color: Theme.secondaryColor
                    truncationMode: TruncationMode.Fade
                }
            }
            menu: ContextMenu {
                MenuItem { text: qsTr("Edit"); onClicked: page.editItem(JSON.parse(model.raw)) }
                MenuItem {
                    text: qsTr("Price history")
                    onClicked: pageStack.push(Qt.resolvedUrl("DataPage.qml"), { title: model.name, path: "/api/v1/shopping/price-history", query: { name: model.name } })
                }
                MenuItem {
                    text: qsTr("Delete")
                    onClicked: {
                        var id = model.itemId
                        li.remorseAction(qsTr("Deleting"), function () { Api.del("/api/v1/shopping/items/" + id, null, page.reload) })
                    }
                }
            }
        }
        ViewPlaceholder {
            enabled: !page.loading && itemsModel.count === 0
            text: qsTr("The list is empty")
            hintText: qsTr("Type above to add items")
        }
        VerticalScrollDecorator { }
    }
}
