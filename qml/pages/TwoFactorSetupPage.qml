import QtQuick 2.0
import Sailfish.Silica 1.0

// Shows the TOTP secret (QR code and text) and asks for the first code.
Page {
    id: page
    property var setup: ({})
    signal confirmed(string code)

    readonly property string secret: {
        var uri = setup.otpauth || setup.otpauth_uri || setup.uri || ""
        var m = String(uri).match(/secret=([A-Z2-7]+)/i)
        return setup.secret || (m ? m[1] : "")
    }

    SilicaFlickable {
        anchors.fill: parent
        contentHeight: column.height + Theme.paddingLarge
        Column {
            id: column
            width: parent.width
            spacing: Theme.paddingMedium
            PageHeader { title: qsTr("Two-factor setup") }
            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * x
                wrapMode: Text.Wrap
                color: Theme.highlightColor
                text: qsTr("Scan the code with an authenticator app on another device, or type the secret into it. Then enter the six-digit code it shows.")
            }
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                width: Math.min(parent.width - 2 * Theme.horizontalPageMargin, Theme.itemSizeHuge * 3)
                height: width
                color: "white"
                visible: qr.status === Image.Ready
                Image {
                    id: qr
                    anchors.fill: parent
                    anchors.margins: Theme.paddingMedium
                    source: page.setup.qr || page.setup.qrCode || page.setup.qr_code || ""
                    sourceSize.width: width
                    sourceSize.height: height
                    smooth: false
                }
            }
            TextField {
                width: parent.width
                readOnly: true
                label: qsTr("Secret")
                text: page.secret
            }
            TextField {
                id: code
                width: parent.width
                label: qsTr("Six-digit code")
                inputMethodHints: Qt.ImhDigitsOnly
                EnterKey.enabled: text.length >= 6
                EnterKey.iconSource: "image://theme/icon-m-enter-accept"
                EnterKey.onClicked: page.confirmed(text)
            }
            Button {
                anchors.horizontalCenter: parent.horizontalCenter
                text: qsTr("Turn on")
                enabled: code.text.length >= 6
                onClicked: page.confirmed(code.text)
            }
        }
    }
}
