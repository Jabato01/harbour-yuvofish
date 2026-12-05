import QtQuick 2.0
import Sailfish.Silica 1.0
import harbour.yuvofish 1.0
import "../components"
import "../js/Util.js" as Util

// The signed-in account: profile, password, two-factor, devices, tokens.
Page {
    id: page
    property var twoFactor: null
    readonly property bool isSession: client.authMode === "session"

    function reloadTwoFactor() {
        if (!isSession) return
        Api.get("/api/v1/auth/2fa", null, function (d) { page.twoFactor = Util.unwrap(d) }, function () {})
    }

    function editProfile() {
        var d = pageStack.push(Qt.resolvedUrl("FormDialog.qml"), {
            title: qsTr("Profile"), isNew: false, values: Api.me,
            fields: [
                { key: "display_name", label: "Name", type: "text", required: true },
                { key: "avatar_color", label: "Colour", type: "color" },
                { key: "email", label: "E-mail", type: "email" },
                { key: "phone", label: "Phone", type: "phone" },
                { key: "birth_date", label: "Date of birth", type: "date" },
                { key: "birth_year_unknown", label: "Year of birth unknown", type: "bool" }
            ]
        })
        d.accepted.connect(function () {
            Api.patch("/api/v1/auth/me/profile", d.body, function () { Api.restore(function () {}); Api.info(qsTr("Saved")) })
        })
    }

    function changePassword() {
        var d = pageStack.push(Qt.resolvedUrl("FormDialog.qml"), {
            title: qsTr("Change password"), isNew: true, acceptText: qsTr("Change"),
            fields: [
                { key: "current_password", label: "Current password", type: "password", required: true },
                { key: "new_password", label: "New password (at least 8 characters)", type: "password", required: true }
            ]
        })
        d.accepted.connect(function () {
            Api.patch("/api/v1/auth/me/password", d.body, function () { Api.info(qsTr("Password changed")) })
        })
    }

    function askCode(title, path, onOk) {
        var d = pageStack.push(Qt.resolvedUrl("FormDialog.qml"), {
            title: title, isNew: true, acceptText: qsTr("Confirm"),
            fields: [{ key: "code", label: "Code from the authenticator app", type: "text", required: true }]
        })
        d.accepted.connect(function () { Api.post(path, { code: d.body.code }, onOk) })
    }

    function setupTwoFactor() {
        Api.post("/api/v1/auth/2fa/setup", {}, function (d) {
            var u = Util.unwrap(d)
            var p = pageStack.push(Qt.resolvedUrl("TwoFactorSetupPage.qml"), { setup: u })
            p.confirmed.connect(function (code) {
                Api.post("/api/v1/auth/2fa/enable", { code: code }, function (r) {
                    reloadTwoFactor()
                    pageStack.pop(page)
                    pageStack.push(Qt.resolvedUrl("DataPage.qml"), { title: qsTr("Recovery codes – write them down"), content: Util.unwrap(r) })
                })
            })
        })
    }

    Component.onCompleted: reloadTwoFactor()

    SilicaFlickable {
        anchors.fill: parent
        contentHeight: column.height + Theme.paddingLarge

        PullDownMenu {
            MenuItem {
                text: qsTr("Sign out")
                onClicked: Remorse.popupAction(page, qsTr("Signing out"), function () { Api.logout(function () { app_goToLogin() }) })
            }
            MenuItem { visible: page.isSession; text: qsTr("Change password"); onClicked: page.changePassword() }
            MenuItem { visible: page.isSession; text: qsTr("Edit profile"); onClicked: page.editProfile() }
        }

        Column {
            id: column
            width: parent.width
            PageHeader { title: qsTr("My account") }

            Avatar {
                anchors.horizontalCenter: parent.horizontalCenter
                size: Theme.itemSizeHuge
                name: Api.me ? Api.me.display_name || "" : ""
                color: Api.me ? Api.me.avatar_color || "#888" : "#888"
                source: Api.me && Api.me.avatar_data ? Api.me.avatar_data : ""
            }
            DetailItem { label: qsTr("Name"); value: Api.me ? Api.me.display_name || "" : "" }
            DetailItem { label: qsTr("Username"); value: Api.me ? Api.me.username || "" : "" }
            DetailItem { label: qsTr("Role"); value: Api.isAdmin ? qsTr("Administrator") : qsTr("Member") }
            DetailItem { label: qsTr("E-mail"); value: Api.me && Api.me.email ? Api.me.email : "—" }
            DetailItem {
                label: qsTr("Signed in with")
                value: ({ session: qsTr("Password"), device: qsTr("Pairing code (device)"), token: qsTr("API token") })[client.authMode] || client.authMode
            }

            SectionHeader { text: qsTr("Two-factor authentication"); visible: page.isSession }
            DetailItem {
                visible: page.isSession && page.twoFactor !== null
                label: qsTr("State")
                value: page.twoFactor && page.twoFactor.enabled ? qsTr("On, %n recovery code(s) left", "", page.twoFactor.recovery_remaining || 0) : qsTr("Off")
            }
            ButtonLayout {
                visible: page.isSession && page.twoFactor !== null
                Button {
                    visible: page.twoFactor && !page.twoFactor.enabled
                    text: qsTr("Turn on")
                    onClicked: page.setupTwoFactor()
                }
                Button {
                    visible: page.twoFactor && page.twoFactor.enabled
                    text: qsTr("New recovery codes")
                    onClicked: page.askCode(qsTr("New recovery codes"), "/api/v1/auth/2fa/recovery-codes", function (r) {
                        pageStack.push(Qt.resolvedUrl("DataPage.qml"), { title: qsTr("Recovery codes – write them down"), content: Util.unwrap(r) })
                        page.reloadTwoFactor()
                    })
                }
                Button {
                    visible: page.twoFactor && page.twoFactor.enabled
                    text: qsTr("Turn off")
                    onClicked: page.askCode(qsTr("Turn off two-factor"), "/api/v1/auth/2fa/disable", page.reloadTwoFactor)
                }
            }

            SectionHeader { text: qsTr("Access") }
            DetailItem {
                label: qsTr("Stored sign-in")
                value: client.secureStorage ? qsTr("Encrypted (Sailfish Secrets)") : qsTr("Memory only, until the app closes")
            }
            BackgroundItem {
                Label {
                    anchors { left: parent.left; leftMargin: Theme.horizontalPageMargin; verticalCenter: parent.verticalCenter }
                    text: qsTr("Signed-in devices")
                    color: parent.highlighted ? Theme.highlightColor : Theme.primaryColor
                }
                onClicked: pageStack.push(Qt.resolvedUrl("CollectionPage.qml"), { collectionKey: "devices" })
            }
            BackgroundItem {
                visible: Api.isAdmin && page.isSession
                Label {
                    anchors { left: parent.left; leftMargin: Theme.horizontalPageMargin; verticalCenter: parent.verticalCenter }
                    text: qsTr("API tokens")
                    color: parent.highlighted ? Theme.highlightColor : Theme.primaryColor
                }
                onClicked: pageStack.push(Qt.resolvedUrl("CollectionPage.qml"), { collectionKey: "apiTokens" })
            }
        }
        VerticalScrollDecorator { }
    }

    function app_goToLogin() {
        pageStack.clear()
        pageStack.push(Qt.resolvedUrl("LoginPage.qml"))
    }
}
