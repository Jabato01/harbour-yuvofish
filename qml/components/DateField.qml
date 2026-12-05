import QtQuick 2.0
import Sailfish.Silica 1.0
import "../js/Util.js" as Util

// A value button holding a "YYYY-MM-DD" text in dateValue; empty when unset.
ValueButton {
    id: root
    property string dateValue: ""
    property bool optional: true

    value: dateValue ? Util.formatDate(dateValue, Qt.DefaultLocaleLongDate) : qsTr("None")
    description: optional && dateValue ? qsTr("Press and hold to clear") : ""

    onClicked: {
        var d = Util.parse(dateValue) || new Date()
        var dialog = pageStack.push("Sailfish.Silica.DatePickerDialog", { date: d })
        dialog.accepted.connect(function () { root.dateValue = Util.isoDate(dialog.date) })
    }
    onPressAndHold: if (optional) dateValue = ""
}
