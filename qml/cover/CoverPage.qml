import QtQuick 2.0
import Sailfish.Silica 1.0
import harbour.yuvomi 1.0
import "../js/Util.js" as Util

// Today's next events and open tasks at a glance.
CoverBackground {
    id: cover
    property var events: []
    property int openTasks: 0

    function reload() {
        if (!Api.signedIn) return
        var today = Util.isoDate(new Date())
        Api.get("/api/v1/calendar/upcoming", null, function (d) { cover.events = Util.listOf(d).slice(0, 4) }, function () {})
        Api.get("/api/v1/dashboard", null, function (d) {
            var u = Util.unwrap(d)
            cover.openTasks = u && u.openTaskCount !== undefined ? u.openTaskCount : 0
        }, function () {})
    }

    onStatusChanged: if (status === Cover.Active) reload()

    Image {
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: Theme.paddingLarge }
        source: "/usr/share/icons/hicolor/172x172/apps/harbour-yuvomi.png"
        width: parent.width * 0.7
        height: width
        opacity: 0.12
    }

    Column {
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.paddingLarge }
        spacing: Theme.paddingSmall
        Label {
            text: "Yuvomi"
            color: Theme.highlightColor
            font.pixelSize: Theme.fontSizeMedium
        }
        Label {
            visible: !Api.signedIn
            width: parent.width
            wrapMode: Text.Wrap
            text: qsTr("Not signed in")
            font.pixelSize: Theme.fontSizeSmall
        }
        Repeater {
            model: cover.events
            Column {
                width: parent.width
                Label {
                    width: parent.width
                    text: modelData.title
                    truncationMode: TruncationMode.Fade
                    font.pixelSize: Theme.fontSizeSmall
                }
                Label {
                    width: parent.width
                    text: Util.formatDateTime(modelData.start_datetime)
                    font.pixelSize: Theme.fontSizeTiny
                    color: Theme.secondaryColor
                }
            }
        }
        Label {
            visible: Api.signedIn && cover.openTasks > 0
            text: qsTr("%n open task(s)", "", cover.openTasks)
            font.pixelSize: Theme.fontSizeExtraSmall
            color: Theme.secondaryHighlightColor
        }
    }

    CoverActionList {
        enabled: Api.signedIn
        CoverAction {
            iconSource: "image://theme/icon-cover-refresh"
            onTriggered: cover.reload()
        }
    }
}
