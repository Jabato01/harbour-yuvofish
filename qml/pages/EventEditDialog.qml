import QtQuick 2.0
import Sailfish.Silica 1.0
import harbour.yuvofish 1.0
import "../components"
import "../js/Util.js" as Util

// Creates or changes a calendar event. scope: "all" (the event or whole
// series), "occurrence" (one date of a series) or "following".
Dialog {
    id: dialog
    property var event: null
    property string day: Util.isoDate(new Date())
    property string scope: "all"
    readonly property bool isNew: !event
    property var calendars: []
    signal saved(var ev)

    function assigneeIds() {
        if (!event) return Api.me ? [Api.me.id] : []
        var a = event.assigned_users || []
        var r = []
        for (var i = 0; i < a.length; i++) r.push(a[i].id || a[i].user_id)
        if (!r.length && event.assigned_to) r = Array.isArray(event.assigned_to) ? event.assigned_to : [event.assigned_to]
        return r
    }

    function body() {
        var allDay = allDaySwitch.checked
        var start = startDate.dateValue + (allDay ? "" : "T" + (startTime.timeValue || "09:00"))
        var end = endDate.dateValue ? endDate.dateValue + (allDay ? "" : "T" + (endTime.timeValue || startTime.timeValue || "10:00")) : null
        var b = {
            title: titleField.text.trim(),
            all_day: allDay,
            start_datetime: start,
            end_datetime: end,
            location: locationField.text.trim() || null,
            description: descriptionArea.text || null,
            visibility: visibilityCombo.value || "all",
            assigned_to: members.selected.length ? members.selected : null,
            countdown: countdownSwitch.checked,
            color: colorField.colorValue || null
        }
        if (scope !== "occurrence") {
            var interval = parseInt(intervalField.text, 10) || 1
            var orig = event ? event.recurrence_rule : null
            // Keep a rule the simple editor cannot show (BYDAY, COUNT...) when
            // its visible parts were not touched.
            if (orig && Util.rruleFreq(orig) === repeatCombo.value && Util.rruleInterval(orig) === interval
                    && Util.rruleUntil(orig) === untilDate.dateValue)
                b.recurrence_rule = orig
            else
                b.recurrence_rule = Util.buildRrule(repeatCombo.value, interval, untilDate.dateValue)
            if (calendarCombo.value) b.local_calendar_id = calendarCombo.value
        }
        if (isNew && !b.end_datetime) delete b.end_datetime
        return b
    }

    canAccept: titleField.text.trim().length > 0 && startDate.dateValue !== ""

    onAccepted: {
        var b = body()
        var ok = function (d) { Api.notifyChanged("calendar"); dialog.saved(Util.unwrap(d)) }
        if (isNew) Api.post("/api/v1/calendar", b, ok)
        else if (scope === "occurrence")
            Api.put("/api/v1/calendar/" + event.series_id + "/occurrences/" + encodeURIComponent(event.recurrence_id), b, ok)
        else if (scope === "following")
            Api.put("/api/v1/calendar/" + event.series_id + "/occurrences/" + encodeURIComponent(event.recurrence_id) + "/following", b, ok)
        else
            Api.put("/api/v1/calendar/" + (event.series_id || event.id), b, ok)
    }

    Component.onCompleted: {
        Api.get("/api/v1/calendar/calendars", null, function (d) {
            var list = Util.listOf(d)
            var opts = [{ value: null, text: qsTr("Default calendar") }]
            for (var i = 0; i < list.length; i++) opts.push({ value: list[i].id, text: list[i].name })
            dialog.calendars = opts
            calendarCombo.value = event && event.local_calendar_id ? event.local_calendar_id : null
        }, function () {})
    }

    SilicaFlickable {
        anchors.fill: parent
        contentHeight: column.height + Theme.paddingLarge

        Column {
            id: column
            width: parent.width

            DialogHeader {
                title: dialog.isNew ? qsTr("New event") : qsTr("Edit event")
                acceptText: dialog.isNew ? qsTr("Create") : qsTr("Save")
            }

            TextField {
                id: titleField
                width: parent.width
                label: qsTr("Title")
                placeholderText: label
                text: dialog.event ? dialog.event.title : ""
                focus: dialog.isNew
            }
            TextSwitch {
                id: allDaySwitch
                text: qsTr("All day")
                checked: dialog.event ? Util.truthy(dialog.event.all_day) : false
            }
            DateField {
                id: startDate
                label: qsTr("Starts")
                optional: false
                dateValue: dialog.event ? String(dialog.event.start_datetime).substring(0, 10) : dialog.day
            }
            TimeField {
                id: startTime
                label: qsTr("Start time")
                visible: !allDaySwitch.checked
                timeValue: dialog.event && Util.hasTime(dialog.event.start_datetime) ? String(dialog.event.start_datetime).substring(11, 16) : "09:00"
            }
            DateField {
                id: endDate
                label: qsTr("Ends")
                dateValue: dialog.event && dialog.event.end_datetime ? String(dialog.event.end_datetime).substring(0, 10) : dialog.day
            }
            TimeField {
                id: endTime
                label: qsTr("End time")
                visible: !allDaySwitch.checked
                timeValue: dialog.event && Util.hasTime(dialog.event.end_datetime) ? String(dialog.event.end_datetime).substring(11, 16) : "10:00"
            }
            TextField {
                id: locationField
                width: parent.width
                label: qsTr("Location")
                placeholderText: label
                text: dialog.event && dialog.event.location ? dialog.event.location : ""
            }
            TextArea {
                id: descriptionArea
                width: parent.width
                label: qsTr("Description")
                placeholderText: label
                text: dialog.event && dialog.event.description ? dialog.event.description : ""
            }

            EnumCombo {
                id: calendarCombo
                visible: dialog.scope !== "occurrence"
                label: qsTr("Calendar")
                options: dialog.calendars
            }
            ColorField {
                id: colorField
                label: qsTr("Own colour")
                colorValue: dialog.event && dialog.event.color ? dialog.event.color : ""
            }
            EnumCombo {
                id: visibilityCombo
                label: qsTr("Visible to")
                options: [
                    { value: "all", text: qsTr("Everyone") },
                    { value: "assignees", text: qsTr("Assigned people") },
                    { value: "private", text: qsTr("Only me") }
                ]
                value: dialog.event && dialog.event.visibility ? dialog.event.visibility : "all"
            }
            TextSwitch {
                id: countdownSwitch
                text: qsTr("Show a countdown")
                checked: dialog.event ? Util.truthy(dialog.event.countdown) : false
            }

            Column {
                width: parent.width
                visible: dialog.scope !== "occurrence"
                SectionHeader { text: qsTr("Repeat") }
                EnumCombo {
                    id: repeatCombo
                    label: qsTr("Repeats")
                    options: [
                        { value: "", text: qsTr("Never") },
                        { value: "DAILY", text: qsTr("Daily") },
                        { value: "WEEKLY", text: qsTr("Weekly") },
                        { value: "MONTHLY", text: qsTr("Monthly") },
                        { value: "YEARLY", text: qsTr("Yearly") }
                    ]
                    value: dialog.event ? Util.rruleFreq(dialog.event.recurrence_rule) : ""
                }
                TextField {
                    id: intervalField
                    visible: repeatCombo.value !== ""
                    width: parent.width
                    label: qsTr("Every n periods")
                    inputMethodHints: Qt.ImhDigitsOnly
                    text: dialog.event ? String(Util.rruleInterval(dialog.event.recurrence_rule)) : "1"
                }
                DateField {
                    id: untilDate
                    visible: repeatCombo.value !== ""
                    label: qsTr("Until")
                    dateValue: dialog.event ? Util.rruleUntil(dialog.event.recurrence_rule) : ""
                }
            }

            MembersSelector {
                id: members
                label: qsTr("Who takes part")
                selected: dialog.assigneeIds()
            }
        }
        VerticalScrollDecorator { }
    }
}
