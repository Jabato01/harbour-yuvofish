import QtQuick 2.0
import Sailfish.Silica 1.0
import harbour.yuvofish 1.0
import "../components"
import "../js/Util.js" as Util

// Household members; administrators also manage accounts here.
Page {
    id: page
    property var users: []
    property bool loading: false

    readonly property var roleOptions: [
        { value: "dad", text: "dad" }, { value: "mom", text: "mom" }, { value: "parent", text: "parent" },
        { value: "child", text: "child" }, { value: "grandparent", text: "grandparent" },
        { value: "relative", text: "relative" }, { value: "other", text: "other" }
    ]

    function fields(isNew) {
        return [
            { key: "display_name", label: "Name", type: "text", required: true },
            { key: "username", label: "Username", type: "text", required: isNew },
            { key: "password", label: isNew ? "Password (at least 8 characters)" : "New password (leave empty to keep)", type: "password", required: isNew },
            { key: "family_role", label: "Family role", type: "enum", options: roleOptions },
            { key: "system_admin", label: "Administrator", type: "bool" },
            { key: "avatar_color", label: "Colour", type: "color" },
            { key: "email", label: "E-mail", type: "email" },
            { key: "phone", label: "Phone", type: "phone" },
            { key: "birth_date", label: "Date of birth", type: "date" },
            { key: "birth_year_unknown", label: "Year of birth unknown", type: "bool" }
        ]
    }

    function reload() {
        loading = true
        var path = Api.isAdmin ? "/api/v1/auth/users" : "/api/v1/family/members"
        Api.get(path, null, function (d) {
            loading = false
            page.users = Util.listOf(d)
            Api.loadMembers()
        }, function (msg) { loading = false; Api.error(msg) })
    }

    function create() {
        var d = pageStack.push(Qt.resolvedUrl("FormDialog.qml"), { title: qsTr("New member"), fields: fields(true), values: {}, isNew: true })
        d.accepted.connect(function () { Api.post("/api/v1/auth/users", d.body, page.reload) })
    }

    function edit(u) {
        var values = Util.clone(u)
        values.system_admin = u.role === "admin"
        var d = pageStack.push(Qt.resolvedUrl("FormDialog.qml"), { title: u.display_name, fields: fields(false), values: values, isNew: false })
        d.accepted.connect(function () {
            var b = d.body
            if (b.password === null) delete b.password
            Api.patch("/api/v1/auth/users/" + u.id, b, page.reload)
        })
    }

    Component.onCompleted: reload()

    SilicaListView {
        id: view
        anchors.fill: parent
        model: page.users
        header: PageHeader { title: qsTr("Family & users") }

        PullDownMenu {
            busy: page.loading
            MenuItem {
                visible: Api.isAdmin
                text: qsTr("Two-factor overview")
                onClicked: pageStack.push(Qt.resolvedUrl("DataPage.qml"), { title: qsTr("Two-factor overview"), path: "/api/v1/auth/2fa/overview" })
            }
            MenuItem {
                visible: Api.isAdmin
                text: qsTr("Role permissions")
                onClicked: pageStack.push(Qt.resolvedUrl("PermissionsPage.qml"))
            }
            MenuItem {
                visible: Api.isAdmin
                text: qsTr("Invitations")
                onClicked: pageStack.push(Qt.resolvedUrl("CollectionPage.qml"), { collectionKey: "invites" })
            }
            MenuItem {
                visible: Api.isAdmin
                text: qsTr("Add member")
                onClicked: page.create()
            }
        }

        delegate: ListItem {
            id: li
            property var user: modelData
            contentHeight: Theme.itemSizeMedium
            menu: Api.isAdmin ? adminMenu : null
            Avatar {
                id: avatar
                anchors { left: parent.left; leftMargin: Theme.horizontalPageMargin; verticalCenter: parent.verticalCenter }
                name: li.user.display_name || li.user.username || ""
                color: li.user.avatar_color || "#888888"
                source: li.user.avatar_data || ""
            }
            Column {
                anchors { left: avatar.right; leftMargin: Theme.paddingMedium; right: parent.right; rightMargin: Theme.horizontalPageMargin; verticalCenter: parent.verticalCenter }
                Label {
                    width: parent.width
                    text: (li.user.display_name || li.user.username) + (li.user.deactivated_at ? " (" + qsTr("deactivated") + ")" : "")
                    truncationMode: TruncationMode.Fade
                    color: li.highlighted ? Theme.highlightColor : Theme.primaryColor
                    opacity: li.user.deactivated_at ? 0.6 : 1
                }
                Label {
                    width: parent.width
                    font.pixelSize: Theme.fontSizeExtraSmall
                    color: Theme.secondaryColor
                    text: [li.user.username ? "@" + li.user.username : "", li.user.family_role ? qsTranslate("Modules", li.user.family_role) : "",
                           li.user.role === "admin" ? qsTr("administrator") : ""].filter(function (s) { return s }).join(" · ")
                }
            }
            onClicked: pageStack.push(Qt.resolvedUrl("DataPage.qml"), { title: li.user.display_name, content: li.user })
            Component {
                id: adminMenu
                ContextMenu {
                    MenuItem { text: qsTr("Edit"); onClicked: page.edit(li.user) }
                    MenuItem {
                        text: qsTr("Personal permissions")
                        onClicked: pageStack.push(Qt.resolvedUrl("PermissionsPage.qml"), { userId: li.user.id, userName: li.user.display_name })
                    }
                    MenuItem {
                        text: qsTr("Sign out of all devices")
                        onClicked: Api.post("/api/v1/auth/users/" + li.user.id + "/devices/sign-out", {}, function () { Api.info(qsTr("Signed out")) })
                    }
                    MenuItem {
                        visible: !Api.me || li.user.id !== Api.me.id
                        text: qsTr("Remove")
                        onClicked: li.remorseAction(qsTr("Removing"), function () {
                            Api.del("/api/v1/auth/users/" + li.user.id, null, function (d) {
                                Api.info(d && d.outcome === "deactivated" ? qsTr("Deactivated: the account still owns data") : qsTr("Removed"))
                                page.reload()
                            })
                        })
                    }
                }
            }
        }
        VerticalScrollDecorator { }
    }
}
