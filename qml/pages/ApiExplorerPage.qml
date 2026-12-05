import QtQuick 2.0
import Sailfish.Silica 1.0
import "../js/Catalog.js" as Catalog

// Every operation of the Yuvomi API, for whatever the app has no screen
// for yet. Generated from the server's OpenAPI modules (tools/gen_catalog.py).
Page {
    id: page
    property string filter: ""

    ListModel { id: ops }

    function rebuild() {
        ops.clear()
        var f = filter.toLowerCase()
        var all = Catalog.operations
        for (var i = 0; i < all.length; i++) {
            var o = all[i]
            if (f && (o.p + " " + o.s + " " + o.m).toLowerCase().indexOf(f) < 0) continue
            ops.append({ m: o.m, p: o.p, s: o.s, g: o.g })
        }
    }

    Component.onCompleted: rebuild()

    SilicaListView {
        id: view
        anchors.fill: parent
        model: ops
        header: Column {
            width: view.width
            PageHeader { title: qsTr("API explorer"); description: qsTr("%n operation(s)", "", ops.count) }
            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * x
                wrapMode: Text.Wrap
                font.pixelSize: Theme.fontSizeExtraSmall
                color: Theme.secondaryHighlightColor
                text: qsTr("Calls go to your server with your sign-in. Requests that change data really change it.")
            }
            SearchField {
                width: parent.width
                placeholderText: qsTr("Filter, e.g. \"calendar\" or \"POST\"")
                onTextChanged: { page.filter = text; filterTimer.restart() }
            }
        }
        section.property: "g"
        section.delegate: SectionHeader { text: section }
        delegate: BackgroundItem {
            height: Theme.itemSizeMedium
            Label {
                id: method
                anchors { left: parent.left; leftMargin: Theme.horizontalPageMargin; verticalCenter: parent.verticalCenter }
                width: Theme.itemSizeMedium
                text: model.m
                font.pixelSize: Theme.fontSizeExtraSmall
                font.bold: true
                color: ({ GET: "#46a758", POST: "#0090ff", PUT: "#f76b15", PATCH: "#ffc53d", DELETE: "#e5484d" })[model.m] || Theme.primaryColor
            }
            Column {
                anchors { left: method.right; right: parent.right; rightMargin: Theme.horizontalPageMargin; verticalCenter: parent.verticalCenter }
                Label {
                    width: parent.width
                    text: model.p.replace("/api/v1", "")
                    font.pixelSize: Theme.fontSizeSmall
                    truncationMode: TruncationMode.Fade
                }
                Label {
                    width: parent.width
                    text: model.s
                    visible: text !== ""
                    font.pixelSize: Theme.fontSizeExtraSmall
                    color: Theme.secondaryColor
                    truncationMode: TruncationMode.Fade
                }
            }
            onClicked: pageStack.push(Qt.resolvedUrl("ApiOperationPage.qml"), { method: model.m, path: model.p, summary: model.s })
        }
        VerticalScrollDecorator { }
    }
    Timer { id: filterTimer; interval: 300; onTriggered: page.rebuild() }
}
