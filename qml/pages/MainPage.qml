import QtQuick 2.0
import Sailfish.Silica 1.0
import harbour.yuvofish 1.0
import "../components"
import "../js/Home.js" as Home
import "../js/Util.js" as Util
import "../js/Modules.js" as Modules

// Overview of today plus the list of modules.
Page {
    id: page
    property var dash: null
    property bool loading: false
    // Home screen layout (order and visibility), see HomeEditPage.
    property var blockLayout: []
    property var moduleLayout: []

    function loadLayout() {
        blockLayout = Home.arrange(Home.BLOCKS, client.value("home/blocks", ""))
        moduleLayout = Home.arrange(Home.moduleIds(Modules.modules), client.value("home/modules", ""))
    }

    function shownBlocks() {
        var r = []
        for (var i = 0; i < blockLayout.length; i++)
            if (blockLayout[i].shown || blockLayout[i].id === "modules") r.push(blockLayout[i].id)
        return r
    }

    function blockComponent(id) {
        switch (id) {
        case "events": return block_events
        case "tasks": return block_tasks
        case "meals": return block_meals
        case "shopping": return block_shopping
        case "birthdays": return block_birthdays
        case "modules": return block_modules
        }
        return null
    }

    function reload() {
        loading = true
        Api.get("/api/v1/dashboard", null, function (d) {
            loading = false
            page.dash = Util.unwrap(d)
        }, function () { loading = false })
        Api.loadMembers()
        Api.loadPreferences()
    }

    function visibleModules() {
        var byId = {}
        for (var i = 0; i < Modules.modules.length; i++) byId[Home.moduleId(Modules.modules[i])] = Modules.modules[i]
        var r = []
        for (var j = 0; j < moduleLayout.length; j++) {
            var m = byId[moduleLayout[j].id]
            if (!m || !moduleLayout[j].shown) continue
            if (m.key && !Api.moduleEnabled(m.key)) continue
            r.push(m)
        }
        return r
    }

    function openModule(m) {
        if (m.page) pageStack.push(Qt.resolvedUrl(m.page))
        else pageStack.push(Qt.resolvedUrl("CollectionPage.qml"), { collectionKey: m.collection })
    }

    function list(key) { return page.dash && page.dash[key] ? page.dash[key] : [] }

    Component.onCompleted: { loadLayout(); reload() }
    onStatusChanged: {
        if (status !== PageStatus.Active) return
        loadLayout()   // back from "Edit home screen"
        if (dash) reload()
    }

    SilicaFlickable {
        anchors.fill: parent
        contentHeight: column.height + Theme.paddingLarge

        PullDownMenu {
            busy: page.loading
            MenuItem { text: qsTr("Settings"); onClicked: pageStack.push(Qt.resolvedUrl("SettingsPage.qml")) }
            MenuItem { text: qsTr("Edit home screen"); onClicked: pageStack.push(Qt.resolvedUrl("HomeEditPage.qml")) }
            MenuItem { text: qsTr("My account"); onClicked: pageStack.push(Qt.resolvedUrl("ProfilePage.qml")) }
            MenuItem { text: qsTr("Search"); onClicked: pageStack.push(Qt.resolvedUrl("SearchPage.qml")) }
            MenuItem { text: qsTr("Refresh"); onClicked: page.reload() }
        }

        Column {
            id: column
            width: parent.width

            PageHeader {
                id: header
                leftMargin: Theme.horizontalPageMargin + Theme.iconSizeMedium + Theme.paddingMedium
                title: (Api.preferences && Api.preferences.app_name) || "YuvoFish"
                description: Api.me ? qsTr("Hello, %1").arg(Api.me.display_name || Api.me.username) : ""
                IconButton {
                    // The header's title sits on the right; the pencil on the left.
                    anchors { left: parent.left; leftMargin: Theme.horizontalPageMargin - Theme.paddingMedium; verticalCenter: parent.verticalCenter }
                    icon.source: "image://theme/icon-m-edit"
                    onClicked: pageStack.push(Qt.resolvedUrl("HomeEditPage.qml"))
                }
            }

            // The blocks in the order and with the visibility set in
            // "Edit home screen" (HomeEditPage, kept on the phone).
            Repeater {
                model: page.shownBlocks()
                Loader {
                    width: column.width
                    sourceComponent: page.blockComponent(modelData)
                }
            }
        }
        VerticalScrollDecorator { }
    }

    Component {
        id: block_events
        Column {
            width: page.width
                SectionHeader { text: qsTr("Coming up"); visible: page.list("upcomingEvents").length > 0 }
                Repeater {
                    model: page.list("upcomingEvents").slice(0, 5)
                    BackgroundItem {
                        width: page.width
                        height: Theme.itemSizeSmall
                        Rectangle {
                            id: dot
                            anchors { left: parent.left; leftMargin: Theme.horizontalPageMargin; verticalCenter: parent.verticalCenter }
                            width: Theme.paddingMedium; height: width; radius: width / 2
                            color: modelData.color || modelData.cal_color || Theme.highlightColor
                        }
                        Label {
                            anchors { left: dot.right; leftMargin: Theme.paddingMedium; right: when.left; rightMargin: Theme.paddingSmall; verticalCenter: parent.verticalCenter }
                            text: modelData.title
                            truncationMode: TruncationMode.Fade
                        }
                        Label {
                            id: when
                            anchors { right: parent.right; rightMargin: Theme.horizontalPageMargin; verticalCenter: parent.verticalCenter }
                            text: Util.formatEventStart(modelData)
                            font.pixelSize: Theme.fontSizeExtraSmall
                            color: Theme.secondaryColor
                        }
                        onClicked: pageStack.push(Qt.resolvedUrl("EventPage.qml"), { eventId: modelData.id, event: modelData })
                    }
                }
        }
    }

    Component {
        id: block_tasks
        Column {
            width: page.width
                SectionHeader { text: qsTr("Urgent tasks"); visible: page.list("urgentTasks").length > 0 }
                Repeater {
                    model: page.list("urgentTasks").slice(0, 5)
                    BackgroundItem {
                        width: page.width
                        height: Theme.itemSizeSmall
                        Label {
                            anchors { left: parent.left; leftMargin: Theme.horizontalPageMargin; right: due.left; rightMargin: Theme.paddingSmall; verticalCenter: parent.verticalCenter }
                            text: modelData.title
                            truncationMode: TruncationMode.Fade
                        }
                        Label {
                            id: due
                            anchors { right: parent.right; rightMargin: Theme.horizontalPageMargin; verticalCenter: parent.verticalCenter }
                            text: Util.formatDate(modelData.due_date)
                            font.pixelSize: Theme.fontSizeExtraSmall
                            color: Theme.secondaryColor
                        }
                        onClicked: pageStack.push(Qt.resolvedUrl("TaskPage.qml"), { taskId: modelData.id })
                    }
                }
        }
    }

    Component {
        id: block_meals
        Column {
            width: page.width
                SectionHeader { text: qsTr("Today's meals"); visible: page.list("todayMeals").length > 0 }
                Repeater {
                    model: page.list("todayMeals")
                    DetailItem {
                        label: qsTranslate("Meals", modelData.meal_type)
                        value: modelData.title
                    }
                }
        }
    }

    Component {
        id: block_shopping
        Column {
            width: page.width
                SectionHeader { text: qsTr("Shopping"); visible: page.list("shoppingLists").length > 0 }
                Repeater {
                    model: page.list("shoppingLists")
                    BackgroundItem {
                        width: page.width
                        height: Theme.itemSizeSmall
                        Label {
                            anchors { left: parent.left; leftMargin: Theme.horizontalPageMargin; verticalCenter: parent.verticalCenter }
                            text: modelData.name
                        }
                        Label {
                            anchors { right: parent.right; rightMargin: Theme.horizontalPageMargin; verticalCenter: parent.verticalCenter }
                            text: modelData.open_count !== undefined ? qsTr("%1 open").arg(modelData.open_count) : ""
                            color: Theme.secondaryColor
                            font.pixelSize: Theme.fontSizeExtraSmall
                        }
                        onClicked: pageStack.push(Qt.resolvedUrl("ShoppingListPage.qml"), { listId: modelData.id, listName: modelData.name })
                    }
                }
        }
    }

    Component {
        id: block_birthdays
        Column {
            width: page.width
                SectionHeader { text: qsTr("Birthdays"); visible: page.list("birthdays").length > 0 }
                Repeater {
                    model: page.list("birthdays").slice(0, 3)
                    Item {
                        width: page.width
                        height: Theme.itemSizeExtraSmall
                        Label {
                            anchors { left: parent.left; leftMargin: Theme.horizontalPageMargin; right: until.left; rightMargin: Theme.paddingSmall; verticalCenter: parent.verticalCenter }
                            text: modelData.name
                            truncationMode: TruncationMode.Fade
                        }
                        Label {
                            id: until
                            anchors { right: parent.right; rightMargin: Theme.horizontalPageMargin; verticalCenter: parent.verticalCenter }
                            text: modelData.days_until === 0 ? qsTr("Today") : qsTr("in %n day(s)", "", modelData.days_until || 0)
                            color: modelData.days_until === 0 ? Theme.highlightColor : Theme.secondaryColor
                            font.pixelSize: Theme.fontSizeExtraSmall
                        }
                    }
                }
        }
    }

    Component {
        id: block_modules
        Column {
            width: page.width
                SectionHeader { text: qsTr("Modules") }
                Grid {
                    id: grid
                    width: parent.width
                    columns: page.isLandscape ? 6 : 3
                    property real cell: width / columns
                    Repeater {
                        model: page.visibleModules()
                        BackgroundItem {
                            width: grid.cell
                            height: grid.cell * 0.9
                            Column {
                                anchors.centerIn: parent
                                width: parent.width - 2 * Theme.paddingSmall
                                spacing: Theme.paddingSmall
                                Image {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    source: modelData.icon + "?" + (parent.parent.highlighted ? Theme.highlightColor : Theme.primaryColor)
                                }
                                Label {
                                    width: parent.width
                                    horizontalAlignment: Text.AlignHCenter
                                    text: qsTranslate("Modules", modelData.title)
                                    font.pixelSize: Theme.fontSizeExtraSmall
                                    wrapMode: Text.Wrap
                                    maximumLineCount: 2
                                    color: parent.parent.highlighted ? Theme.highlightColor : Theme.primaryColor
                                }
                            }
                            onClicked: page.openModule(modelData)
                        }
                    }
                }
        }
    }
}
