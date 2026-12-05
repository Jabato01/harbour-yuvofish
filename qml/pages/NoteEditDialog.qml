import QtQuick 2.0
import Sailfish.Silica 1.0
import harbour.yuvofish 1.0
import "../components"
import "../js/Util.js" as Util

Dialog {
    id: dialog
    property var note: null
    property var categories: []
    readonly property bool isNew: !note
    property var selectedCategories: note ? (note.categories || []).map(function (c) { return c.id }) : []
    signal saved()

    function toggle(id) {
        var s = selectedCategories.slice()
        var i = s.indexOf(id)
        if (i >= 0) s.splice(i, 1); else s.push(id)
        selectedCategories = s
    }

    canAccept: titleField.text.trim().length > 0 || contentArea.text.trim().length > 0

    onAccepted: {
        var b = {
            title: titleField.text.trim() || null,
            content: contentArea.text,
            color: colorField.colorValue || null,
            category_ids: selectedCategories,
            visibility: privateSwitch.checked ? "private" : "all",
            pinned: pinSwitch.checked ? 1 : 0
        }
        var done = function () { Api.notifyChanged("notes"); dialog.saved() }
        if (isNew) Api.post("/api/v1/notes", b, done)
        else Api.put("/api/v1/notes/" + note.id, b, done)
    }

    SilicaFlickable {
        anchors.fill: parent
        contentHeight: column.height + Theme.paddingLarge
        Column {
            id: column
            width: parent.width
            DialogHeader {
                title: dialog.isNew ? qsTr("New note") : qsTr("Edit note")
                acceptText: dialog.isNew ? qsTr("Create") : qsTr("Save")
            }
            TextField {
                id: titleField
                width: parent.width
                label: qsTr("Title")
                placeholderText: label
                text: dialog.note && dialog.note.title ? dialog.note.title : ""
            }
            TextArea {
                id: contentArea
                width: parent.width
                label: qsTr("Note")
                placeholderText: qsTr("Write here. Lines like \"- [ ] bread\" become a checklist.")
                text: dialog.note && dialog.note.content ? dialog.note.content : ""
                focus: dialog.isNew
            }
            ColorField {
                id: colorField
                colorValue: dialog.note && dialog.note.color ? dialog.note.color : ""
            }
            TextSwitch {
                id: pinSwitch
                text: qsTr("Pinned")
                checked: dialog.note ? Util.truthy(dialog.note.pinned) : false
            }
            TextSwitch {
                id: privateSwitch
                text: qsTr("Only visible to me")
                checked: dialog.note ? dialog.note.visibility === "private" : false
            }
            SectionHeader { text: qsTr("Categories"); visible: dialog.categories.length > 0 }
            Repeater {
                model: dialog.categories
                TextSwitch {
                    text: modelData.name
                    checked: dialog.selectedCategories.indexOf(modelData.id) >= 0
                    automaticCheck: false
                    onClicked: dialog.toggle(modelData.id)
                }
            }
        }
        VerticalScrollDecorator { }
    }
}
