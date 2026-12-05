import QtQuick 2.0
import Sailfish.Silica 1.0
import harbour.yuvofish 1.0
import "../components"
import "../js/Util.js" as Util

// The family calendar: a month grid and the events of the chosen day.
Page {
    id: page
    property date month: new Date()
    property date selected: new Date()
    property var events: []
    property var byDay: ({})
    property var calendars: []
    property int filterMember: 0
    property bool loading: false

    readonly property var dayEvents: byDay[Util.isoDate(selected)] || []

    function reload() {
        var start = Util.startOfWeek(new Date(month.getFullYear(), month.getMonth(), 1))
        var end = Util.addDays(start, 41)
        loading = true
        var q = { from: Util.isoDate(start), to: Util.isoDate(end) }
        if (filterMember) q.assigned_to = filterMember
        Api.get("/api/v1/calendar", q, function (d) {
            loading = false
            var list = Util.listOf(d)
            var map = {}
            for (var i = 0; i < list.length; i++) {
                var days = Util.eventDays(list[i])
                for (var j = 0; j < days.length; j++) {
                    if (!map[days[j]]) map[days[j]] = []
                    map[days[j]].push(list[i])
                }
            }
            for (var k in map) map[k].sort(function (a, b) {
                var aa = Util.truthy(a.all_day) ? 0 : 1, bb = Util.truthy(b.all_day) ? 0 : 1
                if (aa !== bb) return aa - bb
                return String(a.start_datetime).localeCompare(String(b.start_datetime))
            })
            page.events = list
            page.byDay = map
        }, function (msg) { loading = false; Api.error(msg) })
        Api.get("/api/v1/calendar/calendars", null, function (d) { page.calendars = Util.listOf(d) }, function () {})
    }

    function calendarColor(id) {
        for (var i = 0; i < calendars.length; i++) if (calendars[i].id === id) return calendars[i].color
        return ""
    }

    function shift(n) { month = Util.addMonths(month, n); reload() }

    function newEvent() {
        var dialog = pageStack.push(Qt.resolvedUrl("EventEditDialog.qml"), { day: Util.isoDate(selected) })
        dialog.saved.connect(reload)
    }

    Component.onCompleted: reload()
    Connections { target: Api; onDataChanged: if (area === "calendar") page.reload() }

    SilicaListView {
        id: view
        anchors.fill: parent
        model: page.dayEvents

        PullDownMenu {
            busy: page.loading
            MenuItem {
                text: qsTr("Calendars")
                onClicked: pageStack.push(Qt.resolvedUrl("CollectionPage.qml"), { collectionKey: "localCalendars" })
            }
            MenuItem {
                text: qsTr("Subscriptions")
                onClicked: pageStack.push(Qt.resolvedUrl("CollectionPage.qml"), { collectionKey: "calendarSubscriptions" })
            }
            MenuItem {
                text: page.filterMember ? qsTr("Show everyone") : qsTr("Only my events")
                onClicked: { page.filterMember = page.filterMember ? 0 : (Api.me ? Api.me.id : 0); page.reload() }
            }
            MenuItem {
                text: qsTr("Upcoming")
                onClicked: pageStack.push(Qt.resolvedUrl("DataPage.qml"), { title: qsTr("Upcoming"), path: "/api/v1/calendar/upcoming" })
            }
            MenuItem {
                text: qsTr("Today")
                onClicked: { page.selected = new Date(); page.month = new Date(); page.reload() }
            }
            MenuItem {
                text: qsTr("New event")
                onClicked: page.newEvent()
            }
        }
        PushUpMenu {
            MenuItem { text: qsTr("Next month"); onClicked: page.shift(1) }
            MenuItem { text: qsTr("Previous month"); onClicked: page.shift(-1) }
        }

        header: Column {
            width: view.width
            PageHeader {
                title: qsTr("Calendar")
                description: Qt.formatDate(page.month, "MMMM yyyy")
            }
            Item {
                width: parent.width
                height: Theme.itemSizeExtraSmall
                IconButton {
                    anchors { left: parent.left; leftMargin: Theme.horizontalPageMargin; verticalCenter: parent.verticalCenter }
                    icon.source: "image://theme/icon-m-left"
                    onClicked: page.shift(-1)
                }
                Label {
                    anchors.centerIn: parent
                    text: Qt.formatDate(page.month, "MMMM yyyy")
                    color: Theme.highlightColor
                    font.pixelSize: Theme.fontSizeLarge
                }
                IconButton {
                    anchors { right: parent.right; rightMargin: Theme.horizontalPageMargin; verticalCenter: parent.verticalCenter }
                    icon.source: "image://theme/icon-m-right"
                    onClicked: page.shift(1)
                }
            }
            MonthGrid {
                month: page.month
                selected: page.selected
                eventsByDay: page.byDay
                onDaySelected: {
                    page.selected = day
                    if (day.getMonth() !== page.month.getMonth()) { page.month = day; page.reload() }
                }
            }
            SectionHeader { text: Qt.formatDate(page.selected, Qt.DefaultLocaleLongDate) }
        }

        delegate: ListItem {
            id: li
            property var ev: modelData
            contentHeight: Math.max(Theme.itemSizeMedium, info.height + 2 * Theme.paddingSmall)
            Rectangle {
                id: bar
                anchors { left: parent.left; leftMargin: Theme.horizontalPageMargin; top: parent.top; bottom: parent.bottom; margins: Theme.paddingSmall }
                width: Theme.paddingSmall
                radius: width / 2
                color: li.ev.color || page.calendarColor(li.ev.local_calendar_id) || Theme.highlightColor
            }
            Column {
                id: info
                anchors { left: bar.right; leftMargin: Theme.paddingMedium; right: parent.right; rightMargin: Theme.horizontalPageMargin; verticalCenter: parent.verticalCenter }
                Label {
                    width: parent.width
                    text: li.ev.title
                    truncationMode: TruncationMode.Fade
                    color: li.highlighted ? Theme.highlightColor : Theme.primaryColor
                }
                Label {
                    width: parent.width
                    font.pixelSize: Theme.fontSizeExtraSmall
                    color: Theme.secondaryColor
                    truncationMode: TruncationMode.Fade
                    text: {
                        var t = Util.truthy(li.ev.all_day) ? qsTr("All day")
                              : Util.formatTime(li.ev.start_datetime) + (li.ev.end_datetime ? " – " + Util.formatTime(li.ev.end_datetime) : "")
                        var who = []
                        var a = li.ev.assigned_users || []
                        for (var i = 0; i < a.length; i++) who.push(a[i].display_name || a[i].name)
                        return t + (li.ev.location ? " · " + li.ev.location : "") + (who.length ? " · " + who.join(", ") : "")
                    }
                }
            }
            onClicked: pageStack.push(Qt.resolvedUrl("EventPage.qml"), { eventId: li.ev.id, event: li.ev })
        }

        ViewPlaceholder {
            enabled: !page.loading && page.dayEvents.length === 0
            text: qsTr("No events")
            hintText: qsTr("Pull down to add one")
            verticalOffset: view.headerItem ? view.headerItem.height / 2 : 0
        }
        VerticalScrollDecorator { }
    }
}
