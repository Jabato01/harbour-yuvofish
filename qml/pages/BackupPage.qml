import QtQuick 2.0
import Sailfish.Silica 1.0
import harbour.yuvofish 1.0
import "../components"
import "../js/Util.js" as Util

// Backups (administrators): status, manual run, download, WebDAV.
Page {
    id: page
    property var backupStatus: null

    function reload() {
        Api.get("/api/v1/backup/status", null, function (d) { page.backupStatus = Util.unwrap(d) })
    }

    Component.onCompleted: reload()

    SilicaFlickable {
        anchors.fill: parent
        contentHeight: column.height + Theme.paddingLarge

        PullDownMenu {
            MenuItem {
                text: qsTr("WebDAV settings")
                onClicked: Api.get("/api/v1/backup/webdav/config", null, function (d) {
                    var dlg = pageStack.push(Qt.resolvedUrl("JsonEditDialog.qml"), { title: qsTr("WebDAV settings"), value: Util.unwrap(d) })
                    dlg.accepted.connect(function () { Api.put("/api/v1/backup/webdav/config", dlg.body, function () { Api.info(qsTr("Saved")) }) })
                })
            }
            MenuItem {
                text: qsTr("Upload a backup to WebDAV")
                onClicked: Api.post("/api/v1/backup/webdav/trigger", {}, function () { Api.info(qsTr("Backup uploaded")); page.reload() })
            }
            MenuItem {
                text: qsTr("Download the database")
                onClicked: client.download("/api/v1/backup/database", "yuvomi-backup-" + Util.isoDate(new Date()) + ".db", function (ok, where) {
                    if (ok) Api.info(qsTr("Saved to %1").arg(where)); else Api.error(where)
                })
            }
            MenuItem {
                text: qsTr("Run a backup now")
                onClicked: Api.post("/api/v1/backup/trigger", {}, function () { Api.info(qsTr("Backup done")); page.reload() })
            }
        }

        Column {
            id: column
            width: parent.width
            PageHeader { title: qsTr("Backup") }
            RecordView { record: page.backupStatus || ({}) }
            BackgroundItem {
                Label {
                    anchors { left: parent.left; leftMargin: Theme.horizontalPageMargin; verticalCenter: parent.verticalCenter }
                    text: qsTr("Backups on WebDAV")
                    color: parent.highlighted ? Theme.highlightColor : Theme.primaryColor
                }
                onClicked: pageStack.push(Qt.resolvedUrl("DataPage.qml"), { title: qsTr("Backups on WebDAV"), path: "/api/v1/backup/webdav/files" })
            }
        }
        VerticalScrollDecorator { }
    }
}
