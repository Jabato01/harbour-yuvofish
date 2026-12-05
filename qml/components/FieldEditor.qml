import QtQuick 2.0
import Sailfish.Silica 1.0
import Sailfish.Pickers 1.0
import harbour.yuvofish 1.0
import "../js/Util.js" as Util

// One form field driven by a description { key, label, type, options, ... }
// (see js/Modules.js). Read the edited value from fieldValue.
Item {
    id: root
    property var field: ({})
    property var initial: null
    property var fieldValue: initial
    property string extraName: ""   // file name, for "file" fields
    // What the date and time pickers start from, set once: the initial value,
    // or a default, in local time.
    property var shown: initial
    readonly property string fieldLabel: qsTranslate("Modules", field.label || field.key)
    width: parent ? parent.width : Screen.width
    height: loader.item ? loader.item.height : 0

    Component.onCompleted: {
        var v = initial
        if ((v === null || v === undefined || v === "") && field.defaultToday) v = Util.isoDate(new Date())
        if ((v === null || v === undefined || v === "") && field.defaultNow) v = Util.isoDateTime(new Date())
        if ((v === null || v === undefined || v === "") && field.defaultHoursAhead) v = Util.isoDateTime(Util.hoursAhead(field.defaultHoursAhead))
        if (field.utc && v) {
            // A UTC stamp from the server is shown in local time and sent back as UTC.
            shown = Util.isoDateTime(Util.parse(v))
            fieldValue = Util.utcStamp(shown)
        } else {
            shown = v
            fieldValue = v
        }
        loader.sourceComponent = pick(field.type)
    }

    function pick(t) {
        switch (t) {
        case "multiline": case "json": return multiline
        case "bool": case "flag": return boolEditor
        case "date": return dateEditor
        case "time": return timeEditor
        case "datetime": return dateTimeEditor
        case "color": return colorEditor
        case "enum": return enumEditor
        case "remoteEnum": return remoteEnumEditor
        case "member": return memberEditor
        case "members": return membersEditor
        case "file": return fileEditor
        default: return textEditor
        }
    }

    Loader { id: loader; width: parent.width }

    Component {
        id: textEditor
        TextField {
            width: root.width
            label: root.fieldLabel + (root.field.required ? " *" : "")
            placeholderText: label
            text: root.initial === null || root.initial === undefined ? "" : String(root.initial)
            echoMode: root.field.type === "password" ? TextInput.Password : TextInput.Normal
            inputMethodHints: {
                switch (root.field.type) {
                // not learnt by the keyboard's word prediction
                case "password": return Qt.ImhSensitiveData | Qt.ImhNoPredictiveText | Qt.ImhNoAutoUppercase
                case "number": case "money": case "cents": case "decimal": return Qt.ImhFormattedNumbersOnly
                case "integer": return Qt.ImhDigitsOnly
                case "url": return Qt.ImhUrlCharactersOnly | Qt.ImhNoAutoUppercase
                case "email": return Qt.ImhEmailCharactersOnly
                case "phone": return Qt.ImhDialableCharactersOnly
                default: return Qt.ImhNone
                }
            }
            onTextChanged: {
                var t = root.field.type
                if (text === "") root.fieldValue = ""
                else if (t === "number" || t === "money") root.fieldValue = Number(text.replace(",", "."))
                else if (t === "integer") root.fieldValue = parseInt(text, 10)
                else if (t === "decimal") root.fieldValue = text.replace(",", ".").replace(/\s/g, "")
                else root.fieldValue = text
            }
        }
    }
    Component {
        id: multiline
        TextArea {
            width: root.width
            label: root.fieldLabel
            placeholderText: label
            text: root.initial === null || root.initial === undefined ? ""
                  : (typeof root.initial === "object" ? JSON.stringify(root.initial, null, 2) : String(root.initial))
            onTextChanged: {
                if (root.field.type === "json") {
                    try { root.fieldValue = text ? JSON.parse(text) : null } catch (e) { root.fieldValue = text }
                } else root.fieldValue = text
            }
        }
    }
    Component {
        id: boolEditor
        TextSwitch {
            width: root.width
            text: root.fieldLabel
            checked: Util.truthy(root.initial)
            onCheckedChanged: root.fieldValue = root.field.type === "flag" ? (checked ? 1 : 0) : checked
        }
    }
    Component {
        id: dateEditor
        DateField {
            width: root.width
            label: root.fieldLabel
            dateValue: root.shown ? String(root.shown).substring(0, 10) : ""
            onDateValueChanged: root.fieldValue = dateValue
        }
    }
    Component {
        id: timeEditor
        TimeField {
            width: root.width
            label: root.fieldLabel
            timeValue: root.shown ? String(root.shown).substring(0, 5) : ""
            onTimeValueChanged: root.fieldValue = timeValue
        }
    }
    Component {
        id: dateTimeEditor
        Column {
            id: dtColumn
            width: root.width
            DateField {
                id: d
                label: root.fieldLabel
                dateValue: root.shown ? String(root.shown).substring(0, 10) : ""
                onDateValueChanged: dtColumn.rebuild()
            }
            TimeField {
                id: tm
                label: qsTr("Time")
                timeValue: Util.hasTime(root.shown) ? String(root.shown).substring(11, 16) : ""
                onTimeValueChanged: dtColumn.rebuild()
            }
            function rebuild() {
                var local = d.dateValue ? d.dateValue + (tm.timeValue ? "T" + tm.timeValue : "T00:00") : ""
                root.fieldValue = root.field.utc ? Util.utcStamp(local) : local
            }
        }
    }
    Component {
        id: colorEditor
        ColorField {
            label: root.fieldLabel
            colorValue: root.initial || ""
            onColorValueChanged: root.fieldValue = colorValue
        }
    }
    Component {
        id: enumEditor
        EnumCombo {
            width: root.width
            label: root.fieldLabel
            options: {
                var o = root.field.options || []
                var r = [{ value: null, text: qsTr("Not set") }]
                for (var i = 0; i < o.length; i++) r.push({ value: o[i].value, text: qsTranslate("Modules", o[i].text) })
                return r
            }
            value: root.initial === undefined ? null : root.initial
            onValueChanged: root.fieldValue = value
        }
    }
    Component {
        id: remoteEnumEditor
        EnumCombo {
            id: remote
            width: root.width
            label: root.fieldLabel
            options: [{ value: root.initial === undefined ? null : root.initial, text: root.initial ? String(root.initial) : qsTr("Not set") }]
            value: root.initial === undefined ? null : root.initial
            onValueChanged: root.fieldValue = value
            Component.onCompleted: {
                Api.get(root.field.source, null, function (d) {
                    var list = Util.listOf(d)
                    var r = [{ value: null, text: qsTr("Not set") }]
                    var flat = function (items, depth) {
                        for (var i = 0; i < items.length; i++) {
                            var it = items[i]
                            r.push({ value: it[root.field.valueField || "id"],
                                     text: Array(depth + 1).join("  ") + Api.seedLabel(it[root.field.textField || "name"] || Util.guessTitle(it)) })
                            if (it.children && it.children.length) flat(it.children, depth + 1)
                            if (it.subcategories && it.subcategories.length) flat(it.subcategories, depth + 1)
                        }
                    }
                    flat(list, 0)
                    var keep = remote.value
                    remote.options = r
                    remote.value = keep
                }, function () {})
            }
        }
    }
    Component {
        id: memberEditor
        MemberPicker {
            width: root.width
            label: root.fieldLabel
            memberId: root.initial === undefined ? null : root.initial
            onMemberIdChanged: root.fieldValue = memberId
        }
    }
    Component {
        id: membersEditor
        MembersSelector {
            width: root.width
            label: root.fieldLabel
            selected: Array.isArray(root.initial) ? root.initial : (root.initial ? [root.initial] : [])
            onSelectedChanged: root.fieldValue = selected
        }
    }
    Component {
        id: fileEditor
        ValueButton {
            width: root.width
            label: root.fieldLabel
            value: root.extraName || qsTr("Choose a file")
            onClicked: {
                var picker = pageStack.push("Sailfish.Pickers.ContentPickerPage", { title: root.fieldLabel })
                picker.selectedContentPropertiesChanged.connect(function () {
                    var p = picker.selectedContentProperties
                    root.extraName = p.fileName
                    root.fieldValue = client.fileToDataUrl(p.filePath)
                })
            }
        }
    }
}
