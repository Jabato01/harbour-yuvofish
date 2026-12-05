import QtQuick 2.0
import Sailfish.Silica 1.0
import harbour.yuvofish 1.0
import "../components"
import "../js/Util.js" as Util

Page {
    id: page
    property var tasks: []
    property string statusFilter: "open"      // open, in_progress, done, all, archived
    property bool onlyMine: false
    property bool loading: false
    property var options: null

    readonly property var priorityColors: ({ urgent: "#e5484d", high: "#f76b15", medium: "#ffc53d", low: "#46a758", none: "transparent" })

    function reload() {
        loading = true
        var q = {}
        if (statusFilter === "archived") q.archived = 1
        else if (statusFilter !== "all") q.status = statusFilter === "open" ? ["open", "in_progress"] : [statusFilter]
        if (onlyMine && Api.me) q.assigned_to = [Api.me.id]
        Api.get("/api/v1/tasks", q, function (d) {
            loading = false
            page.tasks = Util.listOf(d)
        }, function (msg) { loading = false; Api.error(msg) })
    }

    function setStatus(task, status) {
        Api.patch("/api/v1/tasks/" + task.id + "/status", { status: status }, function (d) {
            var u = Util.unwrap(d)
            if (u && u.next_due_date) Api.info(qsTr("Next time: %1").arg(Util.formatDate(u.next_due_date)))
            reload()
        })
    }

    function newTask() {
        var d = pageStack.push(Qt.resolvedUrl("TaskEditDialog.qml"), { options: options })
        d.saved.connect(reload)
    }

    Component.onCompleted: {
        reload()
        Api.get("/api/v1/tasks/meta/options", null, function (d) { page.options = Util.unwrap(d) }, function () {})
    }
    onStatusChanged: if (status === PageStatus.Active && tasks.length) reload()

    SilicaListView {
        id: view
        anchors.fill: parent
        model: page.tasks

        PullDownMenu {
            busy: page.loading
            MenuItem {
                text: qsTr("Categories")
                onClicked: pageStack.push(Qt.resolvedUrl("CollectionPage.qml"), { collectionKey: "taskCategories" })
            }
            MenuItem {
                text: qsTr("Completed history")
                onClicked: pageStack.push(Qt.resolvedUrl("DataPage.qml"), { title: qsTr("Completed history"), path: "/api/v1/tasks/completions" })
            }
            MenuItem {
                text: page.onlyMine ? qsTr("Show everyone's tasks") : qsTr("Only my tasks")
                onClicked: { page.onlyMine = !page.onlyMine; page.reload() }
            }
            MenuItem { text: qsTr("New task"); onClicked: page.newTask() }
        }

        header: Column {
            width: view.width
            PageHeader { title: qsTr("Tasks") }
            EnumCombo {
                label: qsTr("Show")
                options: [
                    { value: "open", text: qsTr("To do") },
                    { value: "in_progress", text: qsTr("In progress") },
                    { value: "done", text: qsTr("Done") },
                    { value: "all", text: qsTr("All") },
                    { value: "archived", text: qsTr("Archived") }
                ]
                value: page.statusFilter
                onValueChanged: if (value && value !== page.statusFilter) { page.statusFilter = value; page.reload() }
            }
        }

        delegate: ListItem {
            id: li
            property var task: modelData
            property bool done: task.status === "done"
            contentHeight: Math.max(Theme.itemSizeMedium, col.height + 2 * Theme.paddingSmall)

            Rectangle {
                anchors { left: parent.left; top: parent.top; bottom: parent.bottom; margins: Theme.paddingSmall }
                width: Theme.paddingSmall / 2
                color: page.priorityColors[li.task.priority] || "transparent"
            }
            Switch {
                id: check
                anchors { left: parent.left; leftMargin: Theme.paddingSmall; verticalCenter: parent.verticalCenter }
                checked: li.done
                automaticCheck: false
                onClicked: page.setStatus(li.task, li.done ? "open" : "done")
            }
            Column {
                id: col
                anchors { left: check.right; right: parent.right; rightMargin: Theme.horizontalPageMargin; verticalCenter: parent.verticalCenter }
                Label {
                    width: parent.width
                    text: li.task.title
                    font.strikeout: li.done
                    truncationMode: TruncationMode.Fade
                    color: li.done ? Theme.secondaryColor : (li.highlighted ? Theme.highlightColor : Theme.primaryColor)
                }
                Label {
                    width: parent.width
                    font.pixelSize: Theme.fontSizeExtraSmall
                    color: {
                        if (li.task.due_date && !li.done && li.task.due_date < Util.isoDate(new Date())) return "#ff6b6b"
                        return Theme.secondaryColor
                    }
                    truncationMode: TruncationMode.Fade
                    text: {
                        var p = []
                        if (li.task.due_date) p.push(Util.formatDate(li.task.due_date) + (li.task.due_time ? " " + li.task.due_time : ""))
                        if (li.task.assigned_name) p.push(li.task.assigned_name)
                        if (li.task.subtask_total) p.push(li.task.subtask_done + "/" + li.task.subtask_total)
                        if (li.task.status === "in_progress") p.push(qsTr("in progress"))
                        if (Util.truthy(li.task.is_recurring)) p.push("↻")
                        if (li.task.points) p.push(qsTr("%n point(s)", "", li.task.points))
                        return p.join(" · ")
                    }
                    visible: text !== ""
                }
            }
            onClicked: pageStack.push(Qt.resolvedUrl("TaskPage.qml"), { taskId: li.task.id, options: page.options })
            menu: ContextMenu {
                MenuItem {
                    visible: li.task.status === "open"
                    text: qsTr("Start")
                    onClicked: page.setStatus(li.task, "in_progress")
                }
                MenuItem {
                    text: li.task.archived_at ? qsTr("Restore") : qsTr("Archive")
                    onClicked: Api.patch("/api/v1/tasks/" + li.task.id + "/archive", { archived: !li.task.archived_at }, page.reload)
                }
                MenuItem {
                    text: qsTr("Delete")
                    onClicked: li.remorseAction(qsTr("Deleting"), function () {
                        Api.del("/api/v1/tasks/" + li.task.id, null, page.reload)
                    })
                }
            }
        }

        ViewPlaceholder {
            enabled: !page.loading && page.tasks.length === 0
            text: qsTr("No tasks")
            hintText: qsTr("Pull down to add one")
        }
        VerticalScrollDecorator { }
    }
}
