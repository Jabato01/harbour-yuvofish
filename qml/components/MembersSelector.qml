import QtQuick 2.0
import Sailfish.Silica 1.0
import harbour.yuvofish 1.0

// Chooses several household members; selected holds their ids.
Column {
    id: root
    property var selected: []
    property string label: qsTr("Assigned to")
    width: parent ? parent.width : Screen.width

    function toggle(id) {
        var s = selected.slice()
        var i = s.indexOf(id)
        if (i >= 0) s.splice(i, 1)
        else s.push(id)
        selected = s
    }

    SectionHeader { text: root.label }
    Repeater {
        model: Api.members
        TextSwitch {
            text: modelData.display_name || modelData.username
            checked: root.selected.indexOf(modelData.id) >= 0
            automaticCheck: false
            onClicked: root.toggle(modelData.id)
        }
    }
}
