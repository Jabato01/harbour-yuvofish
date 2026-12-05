import QtQuick 2.0
import Sailfish.Silica 1.0
import "../components"
import "../js/Util.js" as Util

// A dialog built from field descriptions. After acceptance, body holds the
// request body: on create empty fields are left out, on edit a field that
// was emptied is sent as null.
Dialog {
    id: dialog
    property string title: ""
    property var fields: []
    property var values: ({})
    property bool isNew: true
    property var body: ({})
    property string acceptText: isNew ? qsTr("Create") : qsTr("Save")
    property int revision: 0

    function visibleFields() {
        var r = []
        for (var i = 0; i < fields.length; i++)
            if (!(fields[i].createOnly && !isNew)) r.push(fields[i])
        return r
    }

    function collect() {
        var b = {}
        for (var i = 0; i < repeater.count; i++) {
            var ed = repeater.itemAt(i)
            if (!ed) continue
            var f = ed.field
            var v = ed.fieldValue
            var empty = v === "" || v === undefined || v === null || (typeof v === "number" && isNaN(v))
            if (f.type === "file") {
                if (!empty) { b[f.key] = v; if (f.nameKey && ed.extraName) b[f.nameKey] = ed.extraName }
                continue
            }
            if (empty) {
                if (!isNew && !Util.isEmpty(values[f.key])) b[f.key] = null
                continue
            }
            if (f.type === "cents") v = Math.round(Number(v) * 100)
            b[f.key] = v
        }
        return b
    }

    function missingRequired() {
        for (var i = 0; i < repeater.count; i++) {
            var ed = repeater.itemAt(i)
            if (ed && ed.field.required && Util.isEmpty(ed.fieldValue)) return true
        }
        return false
    }

    canAccept: revision >= 0 && !missingRequired()
    onAccepted: body = collect()

    SilicaFlickable {
        anchors.fill: parent
        contentHeight: column.height + Theme.paddingLarge
        Column {
            id: column
            width: parent.width
            DialogHeader { title: dialog.title; acceptText: dialog.acceptText }
            Repeater {
                id: repeater
                model: dialog.visibleFields()
                FieldEditor {
                    field: modelData
                    initial: dialog.values ? dialog.values[modelData.key] : null
                    onFieldValueChanged: dialog.revision++
                }
            }
        }
        VerticalScrollDecorator { }
    }
}
