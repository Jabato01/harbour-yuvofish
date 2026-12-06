import QtQuick 2.0
import Sailfish.Silica 1.0

// One entry of the home screen layout: a switch to show or hide it and
// arrows to move it up or down.
Item {
    id: row
    property int rowIndex: 0
    property int count: 0
    property bool shown: true
    property bool canHide: true
    property string title
    property string note
    signal toggled()
    signal moved(int delta)

    width: parent ? parent.width : 0
    height: Math.max(sw.height, Theme.itemSizeSmall)

    TextSwitch {
        id: sw
        anchors { left: parent.left; right: up.left; verticalCenter: parent.verticalCenter }
        text: row.title
        description: row.note
        checked: row.shown
        automaticCheck: false
        enabled: row.canHide
        onClicked: row.toggled()
    }
    IconButton {
        id: up
        anchors { right: down.left; verticalCenter: parent.verticalCenter }
        icon.source: "image://theme/icon-m-up"
        enabled: row.rowIndex > 0
        opacity: enabled ? 1 : 0.3
        onClicked: row.moved(-1)
    }
    IconButton {
        id: down
        anchors { right: parent.right; rightMargin: Theme.horizontalPageMargin - Theme.paddingMedium; verticalCenter: parent.verticalCenter }
        icon.source: "image://theme/icon-m-down"
        enabled: row.rowIndex < row.count - 1
        opacity: enabled ? 1 : 0.3
        onClicked: row.moved(1)
    }
}
