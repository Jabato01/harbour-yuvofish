import QtQuick 2.0
import Sailfish.Silica 1.0
import harbour.yuvofish 1.0
import "../components"
import "../js/Util.js" as Util
import "../js/Modules.js" as Modules

// Overview of today plus the list of modules.
Page {
    id: page
    property var dash: null
    property bool loading: false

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
        var r = []
        for (var i = 0; i < Modules.modules.length; i++) {
            var m = Modules.modules[i]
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

    Component.onCompleted: reload()
    onStatusChanged: if (status === PageStatus.Active && dash) reload()

    SilicaFlickable {
        anchors.fill: parent
        contentHeight: column.height + Theme.paddingLarge

        PullDownMenu {
            busy: page.loading
            MenuItem { text: qsTr("Settings"); onClicked: pageStack.push(Qt.resolvedUrl("SettingsPage.qml")) }
            MenuItem { text: qsTr("My account"); onClicked: pageStack.push(Qt.resolvedUrl("ProfilePage.qml")) }
            MenuItem { text: qsTr("Search"); onClicked: pageStack.push(Qt.resolvedUrl("SearchPage.qml")) }
            MenuItem { text: qsTr("Refresh"); onClicked: page.reload() }
        }

        Column {
            id: column
            width: parent.width

            PageHeader {
                title: (Api.preferences && Api.preferences.app_name) || "YuvoFish"
                description: Api.me ? qsTr("Hello, %1").arg(Api.me.display_name || Api.me.username) : ""
            }

            // --- Today ---------------------------------------------------
            SectionHeader { text: qsTr("Coming up"); visible: page.list("upcomingEvents").length > 0 }
            Repeater {
                model: page.list("upcomingEvents").slice(0, 5)
                BackgroundItem {
                    width: column.width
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

            SectionHeader { text: qsTr("Urgent tasks"); visible: page.list("urgentTasks").length > 0 }
            Repeater {
                model: page.list("urgentTasks").slice(0, 5)
                BackgroundItem {
                    width: column.width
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

            SectionHeader { text: qsTr("Today's meals"); visible: page.list("todayMeals").length > 0 }
            Repeater {
                model: page.list("todayMeals")
                DetailItem {
                    label: qsTranslate("Meals", modelData.meal_type)
                    value: modelData.title
                }
            }

            SectionHeader { text: qsTr("Shopping"); visible: page.list("shoppingLists").length > 0 }
            Repeater {
                model: page.list("shoppingLists")
                BackgroundItem {
                    width: column.width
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

            SectionHeader { text: qsTr("Birthdays"); visible: page.list("birthdays").length > 0 }
            Repeater {
                model: page.list("birthdays").slice(0, 3)
                Item {
                    width: column.width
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

            // --- Modules -------------------------------------------------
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
        VerticalScrollDecorator { }
    }
}
