import QtQuick 2.0
import Sailfish.Silica 1.0

Page {
    SilicaFlickable {
        anchors.fill: parent
        contentHeight: column.height + Theme.paddingLarge
        Column {
            id: column
            width: parent.width
            spacing: Theme.paddingMedium
            PageHeader { title: qsTr("About") }
            Image {
                anchors.horizontalCenter: parent.horizontalCenter
                source: "/usr/share/icons/hicolor/172x172/apps/harbour-yuvomi.png"
                width: Theme.iconSizeExtraLarge
                height: width
            }
            Label {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "Yuvomi for Sailfish OS " + client.appVersion
                font.pixelSize: Theme.fontSizeLarge
                color: Theme.highlightColor
            }
            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * x
                wrapMode: Text.Wrap
                text: qsTr("An unofficial client for Yuvomi, the self-hosted family planner. It is not made or endorsed by the Yuvomi project. You need your own Yuvomi server.")
            }
            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * x
                wrapMode: Text.Wrap
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.secondaryColor
                text: qsTr("Your sign-in is kept on this device in the app's own data folder. Nothing is sent anywhere but to the server you enter.")
            }
            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * x
                wrapMode: Text.Wrap
                font.pixelSize: Theme.fontSizeSmall
                text: qsTr("License: MIT")
            }
            Button {
                anchors.horizontalCenter: parent.horizontalCenter
                text: qsTr("Source code of this app")
                onClicked: Qt.openUrlExternally("https://github.com/Jabato01/harbour-yuvomi")
            }
            Button {
                anchors.horizontalCenter: parent.horizontalCenter
                text: qsTr("Yuvomi project")
                onClicked: Qt.openUrlExternally("https://github.com/ulsklyc/yuvomi")
            }
        }
    }
}
