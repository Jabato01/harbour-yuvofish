import QtQuick 2.0
import Sailfish.Silica 1.0
import harbour.yuvofish 1.0

Dialog {
    id: dialog
    property string server
    property bool ignoreSsl
    canAccept: emailField.text.length > 2 && !client.urlProblem(server)

    onAccepted: {
        client.configure(server, ignoreSsl)
        Api.post("/api/v1/auth/forgot-password", { identifier: emailField.text.trim() }, function () {
            Api.info(qsTr("If the account exists and mail is set up, a reset link is on its way."))
        })
    }

    Column {
        width: parent.width
        DialogHeader { title: qsTr("Reset password") }
        Label {
            x: Theme.horizontalPageMargin
            width: parent.width - 2 * x
            wrapMode: Text.Wrap
            color: Theme.secondaryHighlightColor
            text: qsTr("The server sends a reset link by e-mail when the administrator has set up mail.")
        }
        TextField {
            id: emailField
            width: parent.width
            label: qsTr("E-mail or username")
            inputMethodHints: Qt.ImhNoAutoUppercase | Qt.ImhEmailCharactersOnly
        }
    }
}
