import QtQuick 2.0
import Sailfish.Silica 1.0

// Asks whether a change to a repeating event is for this one, this and
// the following ones, or the whole series.
Dialog {
    id: dialog
    property string title
    property bool allowFollowing: true
    property string scope: "occurrence"

    Column {
        width: parent.width
        DialogHeader { title: dialog.title }
        TextSwitch {
            text: qsTr("Only this event")
            checked: dialog.scope === "occurrence"
            automaticCheck: false
            onClicked: dialog.scope = "occurrence"
        }
        TextSwitch {
            visible: dialog.allowFollowing
            text: qsTr("This and following events")
            checked: dialog.scope === "following"
            automaticCheck: false
            onClicked: dialog.scope = "following"
        }
        TextSwitch {
            text: qsTr("All events in the series")
            checked: dialog.scope === "all"
            automaticCheck: false
            onClicked: dialog.scope = "all"
        }
    }
}
