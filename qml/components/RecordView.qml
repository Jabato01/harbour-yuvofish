import QtQuick 2.0
import Sailfish.Silica 1.0
import harbour.yuvofish 1.0
import "../js/Util.js" as Util

// Shows any JSON object: plain values as rows, nested lists and objects as
// links that open them on their own page.
Column {
    id: root
    property var record: ({})
    property var hiddenKeys: ["avatar_data", "photo_data", "image_data", "logo_data", "icon_data", "content_data", "attachment_data"]
    width: parent ? parent.width : Screen.width

    function keysOf(o) {
        var r = []
        if (!o || typeof o !== "object") return r
        for (var k in o) if (hiddenKeys.indexOf(k) < 0) r.push(k)
        return r
    }
    function label(k) { return k.replace(/_/g, " ").replace(/^\w/, function (c) { return c.toUpperCase() }) }
    function show(v, k) {
        if (v === null || v === undefined) return "—"
        if (typeof v === "boolean") return v ? qsTr("Yes") : qsTr("No")
        var s = String(v)
        if (/(_at|_date|datetime|^date$|_on$)/.test(k) && /^\d{4}-\d{2}-\d{2}/.test(s)) return Util.formatDateTime(s)
        return Api.seedLabel(s)
    }

    Repeater {
        model: root.keysOf(root.record)
        Loader {
            width: root.width
            property string key: modelData
            property var val: root.record[modelData]
            sourceComponent: (val !== null && typeof val === "object") ? nested : plain
        }
    }

    Component {
        id: plain
        DetailItem {
            label: root.label(key)
            value: root.show(val, key)
        }
    }
    Component {
        id: nested
        BackgroundItem {
            height: Theme.itemSizeSmall
            enabled: Array.isArray(val) ? val.length > 0 : true
            Label {
                anchors { left: parent.left; leftMargin: Theme.horizontalPageMargin; verticalCenter: parent.verticalCenter }
                text: root.label(key)
                color: parent.highlighted ? Theme.highlightColor : Theme.primaryColor
            }
            Label {
                anchors { right: parent.right; rightMargin: Theme.horizontalPageMargin; verticalCenter: parent.verticalCenter }
                text: Array.isArray(val) ? qsTr("%n item(s)", "", val.length) : "›"
                color: Theme.secondaryColor
            }
            onClicked: pageStack.push(Qt.resolvedUrl("../pages/DataPage.qml"), { title: root.label(key), content: val })
        }
    }
}
