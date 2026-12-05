import QtQuick 2.0
import Sailfish.Silica 1.0
import harbour.yuvofish 1.0
import "../components"
import "../js/Util.js" as Util
import "../js/Modules.js" as Modules

// One record of a collection: all its values, and what can be done with it.
Page {
    id: page
    property string collectionKey
    property var record: ({})
    property var parentId: null
    readonly property var cfg: Modules.collections[collectionKey] || ({})
    readonly property var recordId: record ? record[cfg.idField || "id"] : null

    function reload() {
        if (!cfg.detail) return
        Api.get(Util.fillPath(cfg.detail, runner.params(record, parentId)), null, function (d) {
            var u = Util.unwrap(d)
            if (u && typeof u === "object" && !Array.isArray(u)) page.record = u
        }, function () {})
    }

    Component.onCompleted: reload()
    ActionRunner { id: runner; remorseHost: page }

    SilicaFlickable {
        anchors.fill: parent
        contentHeight: column.height + Theme.paddingLarge

        PullDownMenu {
            MenuItem {
                visible: !!page.cfg.remove
                text: qsTr("Delete")
                onClicked: runner.remove(page.cfg, page.record, page.parentId, null, function () { pageStack.pop() })
            }
            Repeater {
                model: page.cfg.itemActions || []
                MenuItem {
                    visible: !modelData.admin || Api.isAdmin
                    text: qsTranslate("Modules", modelData.label)
                    onClicked: runner.run(modelData, page.record, page.parentId, page.reload)
                }
            }
            MenuItem {
                visible: !!page.cfg.download
                text: qsTr("Download")
                onClicked: {
                    var d = page.cfg.download
                    client.download(Util.fillPath(d.path, page.record), page.record[d.nameField] || "download", function (ok, where) {
                        if (ok) Api.info(qsTr("Saved to %1").arg(where))
                        else Api.error(where)
                    })
                }
            }
            MenuItem {
                visible: !!page.cfg.openUrlField && !!Util.safeExternalUrl(page.record[page.cfg.openUrlField])
                text: qsTr("Open in browser")
                onClicked: Qt.openUrlExternally(Util.safeExternalUrl(page.record[page.cfg.openUrlField]))
            }
            MenuItem {
                visible: !!page.cfg.update
                text: qsTr("Edit")
                onClicked: runner.edit(page.cfg, page.record, page.parentId, function (d) {
                    var u = Util.unwrap(d)
                    if (u && typeof u === "object" && !Array.isArray(u) && u[page.cfg.idField || "id"] !== undefined) page.record = u
                    else page.reload()
                })
            }
        }

        Column {
            id: column
            width: parent.width
            PageHeader {
                title: Api.seedLabel(page.cfg.titleField && page.record[page.cfg.titleField] ? String(page.record[page.cfg.titleField]) : Util.guessTitle(page.record))
                description: qsTranslate("Modules", page.cfg.title || "")
            }

            Repeater {
                model: (page.cfg.children || []).filter(function (c) { return !c.global })
                BackgroundItem {
                    width: column.width
                    Label {
                        anchors { left: parent.left; leftMargin: Theme.horizontalPageMargin; verticalCenter: parent.verticalCenter }
                        text: qsTranslate("Modules", modelData.title)
                        color: parent.highlighted ? Theme.highlightColor : Theme.primaryColor
                    }
                    Image {
                        anchors { right: parent.right; rightMargin: Theme.horizontalPageMargin; verticalCenter: parent.verticalCenter }
                        source: "image://theme/icon-m-right"
                    }
                    onClicked: {
                        if (modelData.collection)
                            pageStack.push(Qt.resolvedUrl("CollectionPage.qml"), {
                                collectionKey: modelData.collection, parentId: page.recordId, parentTitle: Util.guessTitle(page.record)
                            })
                        else
                            pageStack.push(Qt.resolvedUrl("DataPage.qml"), {
                                title: qsTranslate("Modules", modelData.title),
                                path: Util.fillPath(modelData.view, page.record)
                            })
                    }
                }
            }

            SectionHeader { text: qsTr("Details") }
            RecordView { record: page.record }
        }
        VerticalScrollDecorator { }
    }
}
