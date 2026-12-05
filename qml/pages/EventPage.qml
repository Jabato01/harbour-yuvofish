import QtQuick 2.0
import Sailfish.Silica 1.0
import harbour.yuvofish 1.0
import "../components"
import "../js/Util.js" as Util

Page {
    id: page
    property var eventId
    property var event: ({})
    readonly property bool isOccurrence: !!event && !!event.recurrence_id && !!event.series_id
    readonly property bool isSeries: !!event && (!!event.recurrence_rule || isOccurrence)

    function reload() {
        if (isOccurrence) return
        Api.get("/api/v1/calendar/" + eventId, null, function (d) {
            var u = Util.unwrap(d)
            if (u) page.event = u
        }, function () {})
    }

    function askScope(title, callback) {
        if (!isOccurrence) { callback("all"); return }
        var d = pageStack.push(Qt.resolvedUrl("ScopeDialog.qml"), { title: title, allowFollowing: page.event.can_detach_occurrence !== false })
        d.accepted.connect(function () { callback(d.scope) })
    }

    function edit() {
        askScope(qsTr("Change which events?"), function (scope) {
            var d = pageStack.push(Qt.resolvedUrl("EventEditDialog.qml"), { event: page.event, scope: scope })
            d.saved.connect(function (ev) {
                Api.notifyChanged("calendar")
                if (scope === "all") reload()
                else pageStack.pop()
            })
        })
    }

    function removeEvent() {
        askScope(qsTr("Delete which events?"), function (scope) {
            var path
            if (scope === "occurrence") path = "/api/v1/calendar/" + page.event.series_id + "/occurrences/" + encodeURIComponent(page.event.recurrence_id)
            else if (scope === "following") path = "/api/v1/calendar/" + page.event.series_id + "/occurrences/" + encodeURIComponent(page.event.recurrence_id) + "/following"
            else path = "/api/v1/calendar/" + (page.event.series_id || page.event.id)
            Remorse.popupAction(page, qsTr("Deleted"), function () {
                Api.del(path, null, function () {
                    Api.notifyChanged("calendar")
                    pageStack.pop()
                })
            })
        })
    }

    Component.onCompleted: reload()

    SilicaFlickable {
        anchors.fill: parent
        contentHeight: column.height + Theme.paddingLarge

        PullDownMenu {
            MenuItem { text: qsTr("Delete"); onClicked: page.removeEvent() }
            MenuItem {
                visible: !!page.event.attachment_document_id
                text: qsTr("Download attachment")
                onClicked: client.download("/api/v1/documents/" + page.event.attachment_document_id + "/download",
                                           page.event.attachment_name || "attachment", function (ok, where) {
                    if (ok) Api.info(qsTr("Saved to %1").arg(where)); else Api.error(where)
                })
            }
            MenuItem { text: qsTr("Edit"); onClicked: page.edit() }
        }

        Column {
            id: column
            width: parent.width

            PageHeader { title: page.event.title || "" }

            Rectangle {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * x
                height: Theme.paddingSmall
                radius: height / 2
                color: page.event.color || Theme.highlightColor
            }

            DetailItem {
                label: qsTr("When")
                value: {
                    var ev = page.event
                    if (Util.showsAsAllDay(ev)) {
                        var first = String(ev.start_datetime).substring(0, 10), last = Util.allDayLastDay(ev)
                        return Util.formatDate(first, Qt.DefaultLocaleLongDate)
                                + (last > first ? " – " + Util.formatDate(last, Qt.DefaultLocaleLongDate) : "")
                                + " · " + qsTr("All day")
                    }
                    return Util.formatDateTime(ev.start_datetime) + (ev.end_datetime ? " – " + Util.formatDateTime(ev.end_datetime) : "")
                }
            }
            DetailItem { label: qsTr("Where"); value: page.event.location || ""; visible: !!page.event.location }
            DetailItem {
                label: qsTr("Repeats")
                visible: page.isSeries
                value: {
                    var f = Util.rruleFreq(page.event.recurrence_rule)
                    var names = { DAILY: qsTr("Daily"), WEEKLY: qsTr("Weekly"), MONTHLY: qsTr("Monthly"), YEARLY: qsTr("Yearly") }
                    return names[f] || page.event.recurrence_rule || qsTr("Yes")
                }
            }
            DetailItem {
                label: qsTr("Who")
                visible: (page.event.assigned_users || []).length > 0
                value: (page.event.assigned_users || []).map(function (u) { return u.display_name || u.name }).join(", ")
            }
            DetailItem {
                label: qsTr("Visible to")
                value: ({ all: qsTr("Everyone"), assignees: qsTr("Assigned people"), private: qsTr("Only me") })[page.event.visibility] || page.event.visibility || ""
                visible: !!page.event.visibility
            }
            DetailItem { label: qsTr("Calendar"); value: page.event.calendar_name || page.event.external_source || ""; visible: value !== "" }
            DetailItem { label: qsTr("Birthday of"); value: page.event.birthday_name || ""; visible: !!page.event.birthday_name }

            SectionHeader { text: qsTr("Description"); visible: !!page.event.description }
            Label {
                visible: !!page.event.description
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * x
                text: page.event.description || ""
                wrapMode: Text.Wrap
                textFormat: Text.PlainText
                color: Theme.highlightColor
            }
        }
        VerticalScrollDecorator { }
    }
}
