import QtQuick 2.0
import Sailfish.Silica 1.0
import harbour.yuvofish 1.0
import "../components"

// Sign in with a password (full access, including administration), a
// pairing code from the web app, or an API token.
Page {
    id: page
    property bool busy: false
    property bool needsCode: false
    property bool recoveryAvailable: false
    property string error: ""
    property var signInModes: [
        { value: "password", text: qsTr("Username and password") },
        { value: "pairing", text: qsTr("Pairing code") },
        { value: "token", text: qsTr("API token") }
    ]

    function fail(msg) { busy = false; error = msg }

    function done() {
        busy = false
        pageStack.replace(Qt.resolvedUrl("MainPage.qml"))
    }

    function signIn() {
        error = ""
        var problem = client.urlProblem(serverField.text)
        if (problem) { fail(problem); return }
        busy = true
        client.configure(serverField.text, sslSwitch.checked)
        Api.loadVersion(function (v) {
            if (v && v.setup_required) {
                busy = false
                pageStack.push(Qt.resolvedUrl("SetupPage.qml"))
                return
            }
            if (page.needsCode) {
                Api.verifyTwoFactor(codeField.text.trim(), done, fail)
            } else if (modeCombo.value === "password") {
                Api.login(userField.text.trim(), passwordField.text, done, function (recovery) {
                    busy = false
                    page.recoveryAvailable = recovery
                    page.needsCode = true
                    codeField.forceActiveFocus()
                }, fail)
            } else if (modeCombo.value === "pairing") {
                Api.redeemPairingCode(pairField.text.trim(), deviceField.text.trim() || "Sailfish OS", done, fail)
            } else {
                Api.useApiToken(tokenField.text.trim(), done, fail)
            }
        }, function (msg) { fail(qsTr("This does not look like a Yuvomi server: %1").arg(msg)) })
    }

    SilicaFlickable {
        anchors.fill: parent
        contentHeight: column.height + Theme.paddingLarge

        PullDownMenu {
            MenuItem {
                text: qsTr("About")
                onClicked: pageStack.push(Qt.resolvedUrl("AboutPage.qml"))
            }
        }

        Column {
            id: column
            width: parent.width
            spacing: Theme.paddingSmall

            PageHeader { title: qsTr("Sign in to Yuvomi") }

            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * x
                wrapMode: Text.Wrap
                color: Theme.secondaryHighlightColor
                font.pixelSize: Theme.fontSizeSmall
                text: qsTr("Unofficial client for your self-hosted Yuvomi family planner.")
            }

            TextField {
                id: serverField
                width: parent.width
                label: qsTr("Server address")
                placeholderText: "https://yuvomi.example.org"
                text: client.serverUrl
                inputMethodHints: Qt.ImhUrlCharactersOnly | Qt.ImhNoAutoUppercase | Qt.ImhNoPredictiveText
                enabled: !page.needsCode
                EnterKey.iconSource: "image://theme/icon-m-enter-next"
                EnterKey.onClicked: userField.forceActiveFocus()
            }

            TextSwitch {
                id: sslSwitch
                text: qsTr("Accept self-signed certificate")
                description: qsTr("Only for a server on your own network. The first certificate seen is remembered and any other one is refused.")
                checked: client.ignoreSslErrors
                enabled: !page.needsCode
            }

            EnumCombo {
                id: modeCombo
                label: qsTr("Sign in with")
                options: page.signInModes
                value: "password"
                enabled: !page.needsCode
            }

            Column {
                width: parent.width
                visible: modeCombo.value === "password" && !page.needsCode
                TextField {
                    id: userField
                    width: parent.width
                    label: qsTr("Username")
                    inputMethodHints: Qt.ImhNoAutoUppercase | Qt.ImhNoPredictiveText
                    EnterKey.iconSource: "image://theme/icon-m-enter-next"
                    EnterKey.onClicked: passwordField.forceActiveFocus()
                }
                PasswordField {
                    id: passwordField
                    width: parent.width
                    label: qsTr("Password")
                    EnterKey.iconSource: "image://theme/icon-m-enter-accept"
                    EnterKey.onClicked: page.signIn()
                }
                Button {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: qsTr("Forgot password")
                    onClicked: pageStack.push(Qt.resolvedUrl("ForgotPasswordDialog.qml"), { server: serverField.text, ignoreSsl: sslSwitch.checked })
                }
            }

            Column {
                width: parent.width
                visible: page.needsCode
                Label {
                    x: Theme.horizontalPageMargin
                    width: parent.width - 2 * x
                    wrapMode: Text.Wrap
                    color: Theme.highlightColor
                    text: page.recoveryAvailable
                          ? qsTr("Enter the six-digit code from your authenticator app, or one of your recovery codes.")
                          : qsTr("Enter the six-digit code from your authenticator app.")
                }
                TextField {
                    id: codeField
                    width: parent.width
                    label: qsTr("Verification code")
                    inputMethodHints: Qt.ImhNoAutoUppercase | Qt.ImhNoPredictiveText
                    EnterKey.iconSource: "image://theme/icon-m-enter-accept"
                    EnterKey.onClicked: page.signIn()
                }
            }

            Column {
                width: parent.width
                visible: modeCombo.value === "pairing"
                Label {
                    x: Theme.horizontalPageMargin
                    width: parent.width - 2 * x
                    wrapMode: Text.Wrap
                    color: Theme.secondaryHighlightColor
                    font.pixelSize: Theme.fontSizeSmall
                    text: qsTr("In the Yuvomi web app open Settings → Signed-in devices → Add a device, and type the code shown there. A paired device cannot administrate the household.")
                }
                TextField {
                    id: pairField
                    width: parent.width
                    label: qsTr("Pairing code")
                    inputMethodHints: Qt.ImhNoPredictiveText | Qt.ImhPreferUppercase
                }
                TextField {
                    id: deviceField
                    width: parent.width
                    label: qsTr("Name of this device")
                    text: "Sailfish OS"
                }
            }

            Column {
                width: parent.width
                visible: modeCombo.value === "token"
                Label {
                    x: Theme.horizontalPageMargin
                    width: parent.width - 2 * x
                    wrapMode: Text.Wrap
                    color: Theme.secondaryHighlightColor
                    font.pixelSize: Theme.fontSizeSmall
                    text: qsTr("An API token reaches only the modules and rights it was created with.")
                }
                PasswordField {
                    id: tokenField
                    width: parent.width
                    label: qsTr("API token")
                }
            }

            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * x
                visible: !client.secureStorage
                wrapMode: Text.Wrap
                color: Theme.secondaryHighlightColor
                font.pixelSize: Theme.fontSizeSmall
                text: qsTr("The encrypted Sailfish Secrets store is not available, so you will have to sign in again each time the app starts.")
            }

            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * x
                visible: page.error !== ""
                text: page.error
                wrapMode: Text.Wrap
                color: "#ff6b6b"
            }

            Item { width: 1; height: Theme.paddingMedium }

            Button {
                anchors.horizontalCenter: parent.horizontalCenter
                text: page.needsCode ? qsTr("Verify") : qsTr("Sign in")
                enabled: !page.busy && serverField.text.length > 3
                onClicked: page.signIn()
            }
            Button {
                anchors.horizontalCenter: parent.horizontalCenter
                visible: page.needsCode
                text: qsTr("Cancel")
                onClicked: { page.needsCode = false; codeField.text = "" }
            }
            BusyIndicator {
                anchors.horizontalCenter: parent.horizontalCenter
                running: page.busy
                visible: running
            }
        }
    }
}
