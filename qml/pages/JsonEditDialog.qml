import QtQuick 2.0
import Sailfish.Silica 1.0

// Edits a request body as JSON text, for records the app has no form for.
Dialog {
    id: dialog
    property string title: qsTr("Edit as JSON")
    property string hint: ""
    property var value: ({})
    property var body: null
    property bool valid: true

    canAccept: valid
    onAccepted: body = JSON.parse(area.text || "{}")

    SilicaFlickable {
        anchors.fill: parent
        contentHeight: column.height
        Column {
            id: column
            width: parent.width
            DialogHeader { title: dialog.title }
            Label {
                visible: dialog.hint !== ""
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * x
                text: dialog.hint
                wrapMode: Text.Wrap
                font.pixelSize: Theme.fontSizeExtraSmall
                color: Theme.secondaryHighlightColor
            }
            TextArea {
                id: area
                width: parent.width
                font.family: "monospace"
                font.pixelSize: Theme.fontSizeExtraSmall
                text: JSON.stringify(dialog.value === undefined ? {} : dialog.value, null, 2)
                inputMethodHints: Qt.ImhNoAutoUppercase | Qt.ImhNoPredictiveText
                onTextChanged: {
                    try { JSON.parse(text || "{}"); dialog.valid = true } catch (e) { dialog.valid = false }
                }
                label: dialog.valid ? qsTr("JSON") : qsTr("Invalid JSON")
            }
        }
        VerticalScrollDecorator { }
    }
}
