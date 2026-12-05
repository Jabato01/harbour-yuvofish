import QtQuick 2.0
import Sailfish.Silica 1.0
import harbour.yuvofish 1.0

// A fresh Yuvomi server: create the first administrator.
Dialog {
    id: dialog
    canAccept: userField.text.trim().length >= 3 && nameField.text.trim().length > 0 && passwordField.text.length >= 8

    onAccepted: {
        Api.post("/api/v1/auth/setup", {
            username: userField.text.trim(), display_name: nameField.text.trim(), password: passwordField.text
        }, function () {
            Api.login(userField.text.trim(), passwordField.text, function () {
                pageStack.clear()
                pageStack.push(Qt.resolvedUrl("MainPage.qml"))
            }, function () {}, function (msg) { Api.error(msg) })
        })
    }

    Column {
        width: parent.width
        DialogHeader { title: qsTr("Set up Yuvomi"); acceptText: qsTr("Create") }
        Label {
            x: Theme.horizontalPageMargin
            width: parent.width - 2 * x
            wrapMode: Text.Wrap
            color: Theme.highlightColor
            text: qsTr("This server has no accounts yet. Create the first administrator.")
        }
        TextField { id: nameField; width: parent.width; label: qsTr("Your name"); placeholderText: label }
        TextField {
            id: userField
            width: parent.width
            label: qsTr("Username")
            placeholderText: label
            inputMethodHints: Qt.ImhNoAutoUppercase | Qt.ImhNoPredictiveText
        }
        PasswordField { id: passwordField; width: parent.width; label: qsTr("Password (at least 8 characters)") }
    }
}
