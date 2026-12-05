import QtQuick 2.0
import Sailfish.Silica 1.0
import harbour.yuvofish 1.0
import "../components"
import "../js/Util.js" as Util

Page {
    id: page
    property var notes: []
    property var categories: []
    property var categoryFilter: null
    property string filter: ""
    property bool loading: false

    readonly property var shown: notes.filter(function (n) {
        if (categoryFilter && (n.categories || []).map(function (c) { return c.id }).indexOf(categoryFilter) < 0) return false
        if (!filter) return true
        var f = filter.toLowerCase()
        return String(n.title || "").toLowerCase().indexOf(f) >= 0 || String(n.content || "").toLowerCase().indexOf(f) >= 0
    }).sort(function (a, b) {
        var pa = Util.truthy(a.pinned) ? 0 : 1, pb = Util.truthy(b.pinned) ? 0 : 1
        if (pa !== pb) return pa - pb
        return String(b.updated_at).localeCompare(String(a.updated_at))
    })

    function reload() {
        loading = true
        Api.get("/api/v1/notes", null, function (d) { loading = false; page.notes = Util.listOf(d) },
                function (msg) { loading = false; Api.error(msg) })
        Api.get("/api/v1/notes/categories", null, function (d) { page.categories = Util.listOf(d) }, function () {})
    }

    function edit(note) {
        var d = pageStack.push(Qt.resolvedUrl("NoteEditDialog.qml"), { note: note, categories: categories })
        d.saved.connect(reload)
    }

    Component.onCompleted: reload()

    SilicaListView {
        id: view
        anchors.fill: parent
        model: page.shown

        header: Column {
            width: view.width
            PageHeader { title: qsTr("Notes") }
            SearchField {
                width: parent.width
                placeholderText: qsTr("Search notes")
                onTextChanged: page.filter = text
            }
            EnumCombo {
                visible: page.categories.length > 0
                label: qsTr("Category")
                options: {
                    var r = [{ value: null, text: qsTr("All") }]
                    for (var i = 0; i < page.categories.length; i++) r.push({ value: page.categories[i].id, text: page.categories[i].name })
                    return r
                }
                onValueChanged: page.categoryFilter = value
            }
        }

        PullDownMenu {
            busy: page.loading
            MenuItem {
                text: qsTr("Categories")
                onClicked: pageStack.push(Qt.resolvedUrl("CollectionPage.qml"), { collectionKey: "noteCategories" })
            }
            MenuItem { text: qsTr("New note"); onClicked: page.edit(null) }
        }

        delegate: ListItem {
            id: li
            property var note: modelData
            contentHeight: Math.max(Theme.itemSizeLarge, col.height + 2 * Theme.paddingMedium)
            Rectangle {
                anchors { fill: parent; leftMargin: Theme.horizontalPageMargin; rightMargin: Theme.horizontalPageMargin; topMargin: Theme.paddingSmall; bottomMargin: Theme.paddingSmall }
                radius: Theme.paddingSmall
                color: Theme.rgba(li.note.color || "#FFEB3B", 0.18)
                border.color: Theme.rgba(li.note.color || "#FFEB3B", 0.6)
                border.width: 1
            }
            Column {
                id: col
                anchors { left: parent.left; right: parent.right; leftMargin: 2 * Theme.horizontalPageMargin; rightMargin: 2 * Theme.horizontalPageMargin; verticalCenter: parent.verticalCenter }
                Label {
                    width: parent.width
                    text: (Util.truthy(li.note.pinned) ? "📌 " : "") + (li.note.title || qsTr("Untitled"))
                    font.bold: true
                    truncationMode: TruncationMode.Fade
                    color: li.highlighted ? Theme.highlightColor : Theme.primaryColor
                }
                Label {
                    width: parent.width
                    text: String(li.note.content || "").substring(0, 240)
                    wrapMode: Text.Wrap
                    maximumLineCount: 3
                    elide: Text.ElideRight
                    font.pixelSize: Theme.fontSizeExtraSmall
                    color: Theme.secondaryColor
                    visible: text !== ""
                }
            }
            onClicked: page.edit(li.note)
            menu: ContextMenu {
                MenuItem {
                    text: Util.truthy(li.note.pinned) ? qsTr("Unpin") : qsTr("Pin")
                    onClicked: Api.patch("/api/v1/notes/" + li.note.id + "/pin", { pinned: Util.truthy(li.note.pinned) ? 0 : 1 }, page.reload)
                }
                MenuItem {
                    text: qsTr("Delete")
                    onClicked: li.remorseAction(qsTr("Deleting"), function () { Api.del("/api/v1/notes/" + li.note.id, null, page.reload) })
                }
            }
        }
        ViewPlaceholder {
            enabled: !page.loading && page.shown.length === 0
            text: qsTr("No notes")
            hintText: qsTr("Pull down to write one")
        }
        VerticalScrollDecorator { }
    }
}
