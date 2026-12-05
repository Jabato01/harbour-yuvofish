import QtQuick 2.0
import Sailfish.Silica 1.0
import harbour.yuvofish 1.0
import "../components"
import "../js/Util.js" as Util

// Rights per family role, or the personal overrides of one member. The
// stored document is shown and edited as JSON, the catalog explains it.
Page {
    id: page
    property var userId: null
    property string userName: ""
    property string role: "child"
    property var stored: null

    readonly property string path: userId ? "/api/v1/permissions/user/" + userId : "/api/v1/permissions/role/" + role

    function reload() {
        stored = null
        Api.get(path, null, function (d) { page.stored = Util.unwrap(d) })
    }

    Component.onCompleted: reload()

    SilicaFlickable {
        anchors.fill: parent
        contentHeight: column.height + Theme.paddingLarge

        PullDownMenu {
            MenuItem {
                text: qsTr("Permission catalog")
                onClicked: pageStack.push(Qt.resolvedUrl("DataPage.qml"), { title: qsTr("Permission catalog"), path: "/api/v1/permissions/catalog" })
            }
            MenuItem {
                text: qsTr("Edit")
                enabled: page.stored !== null
                onClicked: {
                    var d = pageStack.push(Qt.resolvedUrl("JsonEditDialog.qml"), { title: qsTr("Edit permissions"), value: page.stored, hint: "PUT " + page.path })
                    d.accepted.connect(function () { Api.put(page.path, d.body, function () { Api.info(qsTr("Saved")); page.reload() }) })
                }
            }
        }

        Column {
            id: column
            width: parent.width
            PageHeader {
                title: page.userId ? qsTr("Permissions of %1").arg(page.userName) : qsTr("Role permissions")
            }
            EnumCombo {
                visible: !page.userId
                label: qsTr("Family role")
                options: [
                    { value: "dad", text: "dad" }, { value: "mom", text: "mom" }, { value: "parent", text: "parent" },
                    { value: "child", text: "child" }, { value: "grandparent", text: "grandparent" },
                    { value: "relative", text: "relative" }, { value: "other", text: "other" }
                ]
                value: page.role
                onValueChanged: if (value && value !== page.role) { page.role = value; page.reload() }
            }
            RecordView { record: page.stored && typeof page.stored === "object" ? page.stored : ({}) }
        }
        VerticalScrollDecorator { }
    }
}
