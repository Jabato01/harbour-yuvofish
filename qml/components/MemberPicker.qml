import QtQuick 2.0
import Sailfish.Silica 1.0
import harbour.yuvofish 1.0

// Chooses one household member (or nobody) by id.
ComboBox {
    id: root
    property var memberId: null
    property string noneText: qsTr("Nobody")
    label: qsTr("Assigned to")

    function sync() {
        // The "nobody" entry is always index 0, so member i sits at i + 1.
        var idx = 0
        for (var i = 0; i < Api.members.length; i++)
            if (Api.members[i].id === memberId) idx = i + 1
        currentIndex = idx
    }

    menu: ContextMenu {
        MenuItem {
            text: root.noneText
            onClicked: root.memberId = null
        }
        Repeater {
            model: Api.members
            MenuItem {
                text: modelData.display_name || modelData.username
                onClicked: root.memberId = modelData.id
            }
        }
    }
    onMemberIdChanged: sync()
    Component.onCompleted: sync()
    Connections { target: Api; onMembersChanged: root.sync() }
}
