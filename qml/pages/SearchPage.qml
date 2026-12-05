import QtQuick 2.0
import Sailfish.Silica 1.0
import harbour.yuvofish 1.0
import "../components"
import "../js/Util.js" as Util

// Searches every module at once (GET /api/v1/search).
Page {
    id: page
    property bool loading: false

    ListModel { id: results }

    readonly property var typeNames: ({
        tasks: qsTr("Tasks"), events: qsTr("Events"), notes: qsTr("Notes"), contacts: qsTr("Contacts"),
        items: qsTr("Shopping"), meds: qsTr("Medications"), activities: qsTr("Activities"), waste: qsTr("Waste"),
        recipes: qsTr("Recipes"), pantry: qsTr("Pantry"), inventory: qsTr("Inventory"), documents: qsTr("Documents"),
        birthdays: qsTr("Birthdays"), budget: qsTr("Budget")
    })

    function search(q) {
        if (q.trim().length < 2) { results.clear(); return }
        loading = true
        Api.get("/api/v1/search", { q: q.trim() }, function (d) {
            loading = false
            results.clear()
            var u = Util.unwrap(d) || {}
            for (var type in u) {
                var list = u[type]
                if (!Array.isArray(list)) continue
                for (var i = 0; i < list.length; i++)
                    results.append({ type: type, typeName: page.typeNames[type] || type, title: Util.guessTitle(list[i]),
                                     sub: list[i].excerpt || Util.guessSubtitle(list[i]), raw: JSON.stringify(list[i]) })
            }
        }, function (msg) { loading = false; Api.error(msg) })
    }

    function open(type, rec) {
        switch (type) {
        case "tasks": pageStack.push(Qt.resolvedUrl("TaskPage.qml"), { taskId: rec.id }); break
        case "events": pageStack.push(Qt.resolvedUrl("EventPage.qml"), { eventId: rec.id, event: rec }); break
        case "recipes": pageStack.push(Qt.resolvedUrl("RecipePage.qml"), { recipeId: rec.id }); break
        case "notes": pageStack.push(Qt.resolvedUrl("NoteEditDialog.qml"), { note: rec }); break
        case "items": pageStack.push(Qt.resolvedUrl("ShoppingListPage.qml"), { listId: rec.list_id, listName: rec.list_name || "" }); break
        case "contacts": pageStack.push(Qt.resolvedUrl("ItemPage.qml"), { collectionKey: "contacts", record: rec }); break
        case "birthdays": pageStack.push(Qt.resolvedUrl("ItemPage.qml"), { collectionKey: "birthdays", record: rec }); break
        case "pantry": pageStack.push(Qt.resolvedUrl("ItemPage.qml"), { collectionKey: "pantry", record: rec }); break
        case "inventory": pageStack.push(Qt.resolvedUrl("ItemPage.qml"), { collectionKey: "inventory", record: rec }); break
        case "documents": pageStack.push(Qt.resolvedUrl("ItemPage.qml"), { collectionKey: "documents", record: rec }); break
        case "budget": pageStack.push(Qt.resolvedUrl("ItemPage.qml"), { collectionKey: "budget", record: rec }); break
        case "meds": pageStack.push(Qt.resolvedUrl("ItemPage.qml"), { collectionKey: "medications", record: rec }); break
        case "activities": pageStack.push(Qt.resolvedUrl("ItemPage.qml"), { collectionKey: "activities", record: rec }); break
        default: pageStack.push(Qt.resolvedUrl("DataPage.qml"), { title: Util.guessTitle(rec), content: rec })
        }
    }

    SilicaListView {
        id: view
        anchors.fill: parent
        model: results
        header: Column {
            width: view.width
            PageHeader { title: qsTr("Search") }
            SearchField {
                id: field
                width: parent.width
                placeholderText: qsTr("Search everything")
                focus: true
                onTextChanged: timer.restart()
                Timer { id: timer; interval: 400; onTriggered: page.search(field.text) }
            }
        }
        section.property: "typeName"
        section.delegate: SectionHeader { text: section }
        delegate: BackgroundItem {
            height: Theme.itemSizeMedium
            Column {
                anchors { left: parent.left; right: parent.right; margins: Theme.horizontalPageMargin; verticalCenter: parent.verticalCenter }
                Label { width: parent.width; text: model.title; truncationMode: TruncationMode.Fade }
                Label {
                    width: parent.width
                    text: model.sub
                    visible: text !== ""
                    font.pixelSize: Theme.fontSizeExtraSmall
                    color: Theme.secondaryColor
                    truncationMode: TruncationMode.Fade
                }
            }
            onClicked: page.open(model.type, JSON.parse(model.raw))
        }
        ViewPlaceholder {
            enabled: !page.loading && results.count === 0
            text: qsTr("Type at least two letters")
        }
        VerticalScrollDecorator { }
    }
    BusyIndicator { anchors.centerIn: parent; running: page.loading; size: BusyIndicatorSize.Medium }
}
