import QtQuick 2.0
import Sailfish.Silica 1.0

// A short message sliding in at the top, for errors and confirmations.
MouseArea {
    id: root
    width: parent ? parent.width : Screen.width
    height: Math.max(Theme.itemSizeSmall, label.implicitHeight + 2 * Theme.paddingMedium)
    y: shown ? 0 : -height
    z: 1000
    visible: y > -height
    property bool shown: false
    property bool isError: false

    function show(message, error) {
        label.text = message
        isError = !!error
        shown = true
        timer.restart()
    }

    onClicked: shown = false
    Behavior on y { NumberAnimation { duration: 200; easing.type: Easing.InOutQuad } }

    Rectangle {
        anchors.fill: parent
        color: root.isError ? "#cc3b30" : Theme.highlightBackgroundColor
        opacity: 0.95
    }
    Label {
        id: label
        anchors {
            left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter
            margins: Theme.horizontalPageMargin
        }
        wrapMode: Text.Wrap
        maximumLineCount: 5
        color: "white"
        font.pixelSize: Theme.fontSizeSmall
    }
    Timer {
        id: timer
        interval: root.isError ? 6000 : 2500
        onTriggered: root.shown = false
    }
}
