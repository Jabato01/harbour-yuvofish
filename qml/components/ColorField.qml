import QtQuick 2.0
import Sailfish.Silica 1.0

// Picks a "#RRGGBB" colour with the Silica colour picker.
BackgroundItem {
    id: root
    property string label: qsTr("Colour")
    property string colorValue: ""
    property bool optional: true
    width: parent ? parent.width : Screen.width
    height: Theme.itemSizeMedium

    function toHex(c) {
        function h(v) { var s = Math.round(v * 255).toString(16); return s.length < 2 ? "0" + s : s }
        return "#" + h(c.r) + h(c.g) + h(c.b)
    }

    Label {
        anchors { left: parent.left; leftMargin: Theme.horizontalPageMargin; verticalCenter: parent.verticalCenter }
        text: root.label
        color: root.highlighted ? Theme.highlightColor : Theme.primaryColor
    }
    Rectangle {
        anchors { right: parent.right; rightMargin: Theme.horizontalPageMargin; verticalCenter: parent.verticalCenter }
        width: Theme.iconSizeSmallPlus
        height: width
        radius: width / 4
        color: root.colorValue || "transparent"
        border.color: Theme.secondaryColor
        border.width: root.colorValue ? 0 : 1
    }
    onClicked: {
        var dialog = pageStack.push("Sailfish.Silica.ColorPickerDialog")
        dialog.accepted.connect(function () { root.colorValue = root.toHex(dialog.color) })
    }
    onPressAndHold: if (optional) colorValue = ""
}
