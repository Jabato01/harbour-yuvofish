import QtQuick 2.0
import Sailfish.Silica 1.0
import harbour.yuvofish 1.0
import "../components"
import "../js/Util.js" as Util

Page {
    id: page
    property var taskId
    property var task: null
    property var comments: []
    property var options: null

    readonly property var checklist: {
        var r = []
        if (!task || !task.description) return r
        var lines = String(task.description).split("\n")
        for (var i = 0; i < lines.length; i++) {
            var m = lines[i].match(/^\s*[-*] \[( |x|X)\] (.*)$/)
            if (m) r.push({ line: i + 1, checked: m[1] !== " ", text: m[2], raw: lines[i] })
        }
        return r
    }

    function reload() {
        Api.get("/api/v1/tasks/" + taskId, null, function (d) { page.task = Util.unwrap(d) })
        Api.get("/api/v1/tasks/" + taskId + "/comments", null, function (d) { page.comments = Util.listOf(d) }, function () {})
    }

    function setStatus(status) {
        Api.patch("/api/v1/tasks/" + taskId + "/status", { status: status }, function () { Api.notifyChanged("tasks"); reload() })
    }

    function tick(item) {
        Api.patch("/api/v1/tasks/" + taskId + "/check", { line: item.line, checked: !item.checked, expect: item.raw }, reload)
    }

    Component.onCompleted: reload()

    SilicaFlickable {
        anchors.fill: parent
        contentHeight: column.height + Theme.paddingLarge

        PullDownMenu {
            MenuItem {
                text: qsTr("Delete")
                onClicked: Remorse.popupAction(page, qsTr("Deleted"), function () {
                    Api.del("/api/v1/tasks/" + page.taskId, null, function () { Api.notifyChanged("tasks"); pageStack.pop() })
                })
            }
            MenuItem {
                text: qsTr("Add subtask")
                visible: page.task && !page.task.parent_task_id
                onClicked: {
                    var d = pageStack.push(Qt.resolvedUrl("TaskEditDialog.qml"), { parentId: page.taskId, options: page.options })
                    d.saved.connect(page.reload)
                }
            }
            MenuItem {
                text: qsTr("Edit")
                onClicked: {
                    var d = pageStack.push(Qt.resolvedUrl("TaskEditDialog.qml"), { task: page.task, options: page.options })
                    d.saved.connect(page.reload)
                }
            }
            MenuItem {
                text: page.task && page.task.status === "done" ? qsTr("Reopen") : qsTr("Mark as done")
                onClicked: page.setStatus(page.task.status === "done" ? "open" : "done")
            }
        }

        Column {
            id: column
            width: parent.width
            visible: page.task !== null

            PageHeader { title: page.task ? page.task.title : "" }

            DetailItem {
                label: qsTr("Status")
                value: page.task ? ({ open: qsTr("To do"), in_progress: qsTr("In progress"), done: qsTr("Done") })[page.task.status] || page.task.status : ""
            }
            DetailItem { label: qsTr("Priority"); value: page.task ? qsTranslate("Tasks", page.task.priority || "none") : ""; visible: page.task && page.task.priority && page.task.priority !== "none" }
            DetailItem { label: qsTr("Category"); value: page.task ? (page.task.category || "") : ""; visible: page.task && !!page.task.category }
            DetailItem { label: qsTr("Starts"); value: page.task ? Util.formatDate(page.task.start_date) : ""; visible: page.task && !!page.task.start_date }
            DetailItem {
                label: qsTr("Due")
                value: page.task ? Util.formatDate(page.task.due_date, Qt.DefaultLocaleLongDate) + (page.task.due_time ? " " + page.task.due_time : "") : ""
                visible: page.task && !!page.task.due_date
            }
            DetailItem {
                label: qsTr("Assigned to")
                value: page.task ? (page.task.assigned_users || []).map(function (u) { return u.display_name || u.name }).join(", ") : ""
                visible: value !== ""
            }
            DetailItem { label: qsTr("Points"); value: page.task ? String(page.task.points || 0) : ""; visible: page.task && page.task.points > 0 }
            DetailItem { label: qsTr("Repeats"); value: page.task ? (page.task.recurrence_rule || "") : ""; visible: page.task && Util.truthy(page.task.is_recurring) }
            DetailItem { label: qsTr("Tags"); value: page.task && page.task.tags ? page.task.tags.join(", ") : ""; visible: value !== "" }

            SectionHeader { text: qsTr("Checklist"); visible: page.checklist.length > 0 }
            Repeater {
                model: page.checklist
                TextSwitch {
                    text: modelData.text
                    checked: modelData.checked
                    automaticCheck: false
                    onClicked: page.tick(modelData)
                }
            }

            SectionHeader { text: qsTr("Description"); visible: page.task && !!page.task.description && page.checklist.length === 0 }
            Label {
                visible: page.task && !!page.task.description && page.checklist.length === 0
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * x
                text: page.task ? page.task.description || "" : ""
                wrapMode: Text.Wrap
                color: Theme.highlightColor
            }

            SectionHeader { text: qsTr("Subtasks"); visible: page.task && (page.task.subtasks || []).length > 0 }
            Repeater {
                model: page.task ? page.task.subtasks || [] : []
                TextSwitch {
                    text: modelData.title
                    checked: modelData.status === "done"
                    automaticCheck: false
                    onClicked: Api.patch("/api/v1/tasks/" + modelData.id + "/status", { status: checked ? "open" : "done" }, page.reload)
                    onPressAndHold: pageStack.push(Qt.resolvedUrl("TaskPage.qml"), { taskId: modelData.id, options: page.options })
                }
            }

            SectionHeader { text: qsTr("Comments") }
            Repeater {
                model: page.comments
                ListItem {
                    contentHeight: commentCol.height + 2 * Theme.paddingSmall
                    Column {
                        id: commentCol
                        x: Theme.horizontalPageMargin
                        width: parent.width - 2 * x
                        anchors.verticalCenter: parent.verticalCenter
                        Label {
                            text: (modelData.author_name || modelData.display_name || "") + " · " + Util.formatDateTime(modelData.created_at)
                            font.pixelSize: Theme.fontSizeExtraSmall
                            color: Theme.secondaryHighlightColor
                        }
                        Label {
                            width: parent.width
                            text: modelData.comment || modelData.body || ""
                            wrapMode: Text.Wrap
                        }
                    }
                    menu: ContextMenu {
                        MenuItem {
                            text: qsTr("Delete")
                            onClicked: {
                                var commentId = modelData.id
                                Remorse.popupAction(page, qsTr("Deleted"), function () {
                                    Api.del("/api/v1/tasks/" + page.taskId + "/comments/" + commentId, null, page.reload)
                                })
                            }
                        }
                    }
                }
            }
            TextField {
                id: commentField
                width: parent.width
                placeholderText: qsTr("Write a comment")
                label: qsTr("Comment")
                EnterKey.enabled: text.trim().length > 0
                EnterKey.iconSource: "image://theme/icon-m-enter-accept"
                EnterKey.onClicked: {
                    Api.post("/api/v1/tasks/" + page.taskId + "/comments", { comment: text.trim() }, function () {
                        commentField.text = ""
                        page.reload()
                    })
                }
            }
        }
        VerticalScrollDecorator { }
    }
    BusyIndicator { anchors.centerIn: parent; size: BusyIndicatorSize.Large; running: page.task === null }
}
