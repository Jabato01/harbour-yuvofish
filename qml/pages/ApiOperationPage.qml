import QtQuick 2.0
import Sailfish.Silica 1.0
import harbour.yuvofish 1.0
import "../js/Util.js" as Util

// Fills in and sends one API operation, then shows the answer.
Page {
    id: page
    property string method: "GET"
    property string path: ""
    property string summary: ""
    property var pathParams: {
        var r = []
        var re = /\{([A-Za-z_]+)\}/g, m
        while ((m = re.exec(path)) !== null) r.push(m[1])
        return r
    }
    property bool sending: false
    property int httpStatus: -1
    property string response: ""
    property var responseData: null
    property string copied: ""

    // The clipboard is shared by every app: what this page put there is
    // removed again after a minute.
    Timer {
        id: clipboardTimer
        interval: 60000
        onTriggered: if (Clipboard.text === page.copied) Clipboard.text = ""
    }

    function copyAnswer() {
        var text = page.response
        if (page.responseData !== null)
            text = JSON.stringify(Util.redactSecrets(page.responseData), null, 2)
        Clipboard.text = text
        page.copied = text
        clipboardTimer.restart()
        Api.info(qsTr("Copied without secrets; the clipboard is cleared in a minute"))
    }

    function confirmAndSend() {
        if (method === "DELETE")
            Remorse.popupAction(page, qsTr("Sending DELETE"), send)
        else
            send()
    }

    ListModel { id: paramValues }

    Component.onCompleted: {
        for (var i = 0; i < pathParams.length; i++) paramValues.append({ name: pathParams[i], value: "" })
    }

    function send() {
        var params = {}
        for (var i = 0; i < paramValues.count; i++) params[paramValues.get(i).name] = paramValues.get(i).value
        var url = Util.fillPath(path, params)
        var q = queryField.text.trim()
        if (q) url += (q.charAt(0) === "?" ? "" : "?") + q
        var body = null
        if (method !== "GET" && bodyArea.text.trim()) {
            try { body = JSON.parse(bodyArea.text) } catch (e) { Api.error(qsTr("The body is not valid JSON")); return }
        } else if (method === "POST" || method === "PUT" || method === "PATCH") {
            body = {}
        }
        sending = true
        client.request(method, url, body === null ? "" : JSON.stringify(body), function (st, text, err) {
            sending = false
            page.httpStatus = st
            var pretty = text
            page.responseData = null
            try { page.responseData = JSON.parse(text); pretty = JSON.stringify(page.responseData, null, 2) } catch (e) {}
            page.response = (err ? err + "\n\n" : "") + pretty
        })
    }

    SilicaFlickable {
        anchors.fill: parent
        contentHeight: column.height + Theme.paddingLarge

        PullDownMenu {
            MenuItem {
                text: qsTr("Browse the answer")
                enabled: page.httpStatus >= 200 && page.httpStatus < 300
                onClicked: {
                    var d = null
                    try { d = JSON.parse(page.response) } catch (e) {}
                    pageStack.push(Qt.resolvedUrl("DataPage.qml"), { title: page.path, content: Util.unwrap(d) })
                }
            }
            MenuItem {
                text: qsTr("Copy the answer")
                enabled: page.response !== ""
                onClicked: page.copyAnswer()
            }
            MenuItem {
                text: page.method === "GET" ? qsTr("Send") : qsTr("Send – this changes data")
                onClicked: page.confirmAndSend()
            }
        }

        Column {
            id: column
            width: parent.width
            PageHeader { title: page.method; description: page.path }
            Label {
                visible: page.summary !== ""
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * x
                text: page.summary
                wrapMode: Text.Wrap
                color: Theme.highlightColor
            }
            Repeater {
                model: paramValues
                TextField {
                    width: column.width
                    label: model.name
                    placeholderText: model.name
                    onTextChanged: paramValues.setProperty(index, "value", text)
                }
            }
            TextField {
                id: queryField
                width: parent.width
                label: qsTr("Query string, e.g. from=2026-01-01&to=2026-01-31")
                placeholderText: label
                inputMethodHints: Qt.ImhNoAutoUppercase | Qt.ImhNoPredictiveText | Qt.ImhUrlCharactersOnly
            }
            TextArea {
                id: bodyArea
                visible: page.method !== "GET"
                width: parent.width
                label: qsTr("JSON body")
                placeholderText: "{ }"
                font.family: "monospace"
                font.pixelSize: Theme.fontSizeExtraSmall
                inputMethodHints: Qt.ImhNoAutoUppercase | Qt.ImhNoPredictiveText
            }
            Button {
                anchors.horizontalCenter: parent.horizontalCenter
                text: qsTr("Send")
                enabled: !page.sending
                onClicked: page.confirmAndSend()
            }
            BusyIndicator { anchors.horizontalCenter: parent.horizontalCenter; running: page.sending; visible: running }
            SectionHeader { text: page.httpStatus >= 0 ? qsTr("Answer: HTTP %1").arg(page.httpStatus) : ""; visible: page.httpStatus >= 0 }
            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * x
                text: page.response
                wrapMode: Text.WrapAnywhere
                font.family: "monospace"
                font.pixelSize: Theme.fontSizeExtraSmall
                color: page.httpStatus >= 400 || page.httpStatus === 0 ? "#ff6b6b" : Theme.primaryColor
                textFormat: Text.PlainText
            }
        }
        VerticalScrollDecorator { }
    }
}
