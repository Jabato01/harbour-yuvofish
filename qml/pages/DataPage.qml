import QtQuick 2.0
import Sailfish.Silica 1.0
import harbour.yuvofish 1.0
import "../components"
import "../js/Util.js" as Util

// A read-only view of any API answer. Given a path it loads it (with an
// optional month/range period); given data it shows that directly.
Page {
    id: page
    property string title: ""
    property string path: ""
    property var query: null
    property string period: ""      // "", "month" or "range"
    property var content: null
    property bool loading: false
    property date anchor: new Date()

    readonly property bool isList: Array.isArray(content)

    function periodQuery() {
        var q = {}
        if (query) for (var k in query) q[k] = query[k]
        if (period === "month") q.month = Util.isoDate(anchor).substring(0, 7)
        if (period === "range") {
            var first = new Date(anchor.getFullYear(), anchor.getMonth(), 1)
            var last = new Date(anchor.getFullYear(), anchor.getMonth() + 1, 0)
            q.from = Util.isoDate(first)
            q.to = Util.isoDate(last)
        }
        return q
    }

    function reload() {
        if (!path) return
        loading = true
        Api.get(path, periodQuery(), function (d) {
            loading = false
            var u = Util.unwrap(d)
            page.content = (u && typeof u === "object") ? u : d
        }, function (msg) { loading = false; Api.error(msg) })
    }

    Component.onCompleted: reload()

    SilicaListView {
        id: view
        anchors.fill: parent
        model: page.isList ? page.content : 0

        header: Column {
            width: view.width
            PageHeader {
                title: page.title
                description: page.period === "month" || page.period === "range" ? Qt.formatDate(page.anchor, "MMMM yyyy") : ""
            }
            RecordView {
                visible: !page.isList && page.content !== null
                record: !page.isList && page.content && typeof page.content === "object" ? page.content : ({})
            }
            Label {
                visible: page.content !== null && typeof page.content !== "object"
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * x
                wrapMode: Text.Wrap
                text: page.content !== null ? String(page.content) : ""
            }
        }

        PullDownMenu {
            visible: page.path !== ""
            MenuItem {
                visible: page.period !== ""
                text: qsTr("Next month")
                onClicked: { page.anchor = Util.addMonths(page.anchor, 1); page.reload() }
            }
            MenuItem {
                visible: page.period !== ""
                text: qsTr("Previous month")
                onClicked: { page.anchor = Util.addMonths(page.anchor, -1); page.reload() }
            }
            MenuItem {
                text: qsTr("Refresh")
                onClicked: page.reload()
            }
        }

        delegate: ListItem {
            contentHeight: Theme.itemSizeMedium
            property var row: modelData
            Column {
                anchors { left: parent.left; right: parent.right; margins: Theme.horizontalPageMargin; verticalCenter: parent.verticalCenter }
                Label {
                    width: parent.width
                    text: Util.guessTitle(row)
                    truncationMode: TruncationMode.Fade
                    color: highlighted ? Theme.highlightColor : Theme.primaryColor
                }
                Label {
                    width: parent.width
                    text: Util.guessSubtitle(row)
                    visible: text !== ""
                    truncationMode: TruncationMode.Fade
                    font.pixelSize: Theme.fontSizeExtraSmall
                    color: Theme.secondaryColor
                }
            }
            onClicked: if (row !== null && typeof row === "object")
                           pageStack.push(Qt.resolvedUrl("DataPage.qml"), { title: Util.guessTitle(row), content: row })
        }

        ViewPlaceholder {
            enabled: !page.loading && (page.content === null || (page.isList && page.content.length === 0))
            text: qsTr("Nothing here")
        }
        VerticalScrollDecorator { }
    }
    BusyIndicator { anchors.centerIn: parent; size: BusyIndicatorSize.Large; running: page.loading }
}
