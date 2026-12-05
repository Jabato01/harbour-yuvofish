import QtQuick 2.0
import Sailfish.Silica 1.0

// A combo box over [{ value, text }] that reads and writes `value`.
ComboBox {
    id: root
    property var options: []
    property var value: null

    function sync() {
        var idx = -1
        for (var i = 0; i < options.length; i++)
            if (options[i].value === value) idx = i
        if (idx < 0 && options.length && value === null) idx = 0
        currentIndex = idx
    }

    menu: ContextMenu {
        Repeater {
            model: root.options
            MenuItem {
                text: modelData.text
                onClicked: root.value = modelData.value
            }
        }
    }
    onValueChanged: sync()
    onOptionsChanged: sync()
    Component.onCompleted: sync()
}
