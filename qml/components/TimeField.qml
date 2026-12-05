import QtQuick 2.0
import Sailfish.Silica 1.0

// A value button holding an "HH:MM" text in timeValue; empty when unset.
ValueButton {
    id: root
    property string timeValue: ""
    property bool optional: true

    value: timeValue ? timeValue : qsTr("None")
    description: optional && timeValue ? qsTr("Press and hold to clear") : ""

    onClicked: {
        var parts = (timeValue || "12:00").split(":")
        var dialog = pageStack.push("Sailfish.Silica.TimePickerDialog", {
            hour: parseInt(parts[0], 10), minute: parseInt(parts[1], 10), hourMode: DateTime.TwentyFourHours
        })
        dialog.accepted.connect(function () {
            root.timeValue = (dialog.hour < 10 ? "0" : "") + dialog.hour + ":" + (dialog.minute < 10 ? "0" : "") + dialog.minute
        })
    }
    onPressAndHold: if (optional) timeValue = ""
}
