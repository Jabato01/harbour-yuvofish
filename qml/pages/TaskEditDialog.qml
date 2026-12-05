import QtQuick 2.0
import Sailfish.Silica 1.0
import harbour.yuvofish 1.0
import "../components"
import "../js/Util.js" as Util

Dialog {
    id: dialog
    property var task: null
    property var parentId: null
    property var options: null
    readonly property bool isNew: !task
    signal saved()

    function categoryOptions() {
        var r = [{ value: null, text: qsTr("No category") }]
        var c = options && options.categories ? options.categories : []
        for (var i = 0; i < c.length; i++) r.push({ value: c[i].key, text: c[i].name || c[i].key })
        return r
    }

    function assignees() {
        if (!task) return []
        var a = task.assigned_users || []
        var r = []
        for (var i = 0; i < a.length; i++) r.push(a[i].id || a[i].user_id)
        if (!r.length && task.assigned_to) r.push(task.assigned_to)
        return r
    }

    canAccept: titleField.text.trim().length > 0

    onAccepted: {
        var interval = parseInt(intervalField.text, 10) || 1
        var rule = Util.buildRrule(repeatCombo.value, interval, "")
        if (task && task.recurrence_rule && Util.rruleFreq(task.recurrence_rule) === repeatCombo.value
                && Util.rruleInterval(task.recurrence_rule) === interval)
            rule = task.recurrence_rule
        var tags = tagsField.text.split(",").map(function (s) { return s.trim() }).filter(function (s) { return s.length })
        var b = {
            title: titleField.text.trim(),
            description: descriptionArea.text || null,
            category: categoryCombo.value || null,
            priority: priorityCombo.value || "none",
            start_date: startDate.dateValue || null,
            due_date: dueDate.dateValue || null,
            due_time: dueDate.dateValue && dueTime.timeValue ? dueTime.timeValue : null,
            assigned_to: members.selected.length ? members.selected : null,
            tags: tags,
            points: parseInt(pointsField.text, 10) || 0,
            visibility: visibilityCombo.value || "all",
            is_recurring: !!rule,
            recurrence_rule: rule,
            recurrence_from_completion: fromCompletion.checked
        }
        // The server takes a category key or nothing, never null.
        if (!b.category) delete b.category
        if (parentId) b.parent_task_id = parentId
        var done = function () { Api.notifyChanged("tasks"); dialog.saved() }
        if (isNew) Api.post("/api/v1/tasks", b, done)
        else Api.put("/api/v1/tasks/" + task.id, b, done)
    }

    SilicaFlickable {
        anchors.fill: parent
        contentHeight: column.height + Theme.paddingLarge
        Column {
            id: column
            width: parent.width
            DialogHeader {
                title: dialog.isNew ? (dialog.parentId ? qsTr("New subtask") : qsTr("New task")) : qsTr("Edit task")
                acceptText: dialog.isNew ? qsTr("Create") : qsTr("Save")
            }
            TextField {
                id: titleField
                width: parent.width
                label: qsTr("Title")
                placeholderText: label
                text: dialog.task ? dialog.task.title : ""
                focus: dialog.isNew
            }
            TextArea {
                id: descriptionArea
                width: parent.width
                label: qsTr("Description")
                placeholderText: qsTr("Description. Lines like \"- [ ] milk\" become a checklist.")
                text: dialog.task && dialog.task.description ? dialog.task.description : ""
            }
            EnumCombo {
                id: priorityCombo
                label: qsTr("Priority")
                options: [
                    { value: "none", text: qsTr("None") },
                    { value: "low", text: qsTr("Low") },
                    { value: "medium", text: qsTr("Medium") },
                    { value: "high", text: qsTr("High") },
                    { value: "urgent", text: qsTr("Urgent") }
                ]
                value: dialog.task ? dialog.task.priority || "none" : "none"
            }
            EnumCombo {
                id: categoryCombo
                label: qsTr("Category")
                options: dialog.categoryOptions()
                value: dialog.task ? dialog.task.category || null : null
            }
            DateField { id: startDate; label: qsTr("Starts"); dateValue: dialog.task && dialog.task.start_date ? dialog.task.start_date : "" }
            DateField { id: dueDate; label: qsTr("Due"); dateValue: dialog.task && dialog.task.due_date ? dialog.task.due_date : "" }
            TimeField {
                id: dueTime
                visible: dueDate.dateValue !== ""
                label: qsTr("Due time")
                timeValue: dialog.task && dialog.task.due_time ? dialog.task.due_time : ""
            }
            TextField {
                id: tagsField
                width: parent.width
                label: qsTr("Tags, separated by commas")
                placeholderText: label
                text: dialog.task && dialog.task.tags ? dialog.task.tags.join(", ") : ""
            }
            TextField {
                id: pointsField
                width: parent.width
                label: qsTr("Reward points")
                inputMethodHints: Qt.ImhDigitsOnly
                text: dialog.task ? String(dialog.task.points || 0)
                                  : String(dialog.options && dialog.options.default_points ? dialog.options.default_points : 0)
            }
            EnumCombo {
                id: visibilityCombo
                label: qsTr("Visible to")
                options: [
                    { value: "all", text: qsTr("Everyone") },
                    { value: "assignees", text: qsTr("Assigned people") },
                    { value: "private", text: qsTr("Only me") }
                ]
                value: dialog.task && dialog.task.visibility ? dialog.task.visibility : "all"
            }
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
                value: dialog.task ? Util.rruleFreq(dialog.task.recurrence_rule) : ""
            }
            TextField {
                id: intervalField
                visible: repeatCombo.value !== ""
                width: parent.width
                label: qsTr("Every n periods")
                inputMethodHints: Qt.ImhDigitsOnly
                text: dialog.task ? String(Util.rruleInterval(dialog.task.recurrence_rule)) : "1"
            }
            TextSwitch {
                id: fromCompletion
                visible: repeatCombo.value !== ""
                text: qsTr("Count from the day it is done")
                checked: dialog.task ? Util.truthy(dialog.task.recurrence_from_completion) : false
            }
            MembersSelector {
                id: members
                selected: dialog.assignees()
            }
        }
        VerticalScrollDecorator { }
    }
}
