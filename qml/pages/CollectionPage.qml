import QtQuick 2.0
import Sailfish.Silica 1.0
import harbour.yuvofish 1.0
import "../components"
import "../js/Util.js" as Util
import "../js/Modules.js" as Modules

// A list of records of one collection (see js/Modules.js), with create,
// edit, delete, actions, sub-collections and extra views.
Page {
    id: page
    property string collectionKey
    property var parentId: null
    property string parentTitle: ""
    readonly property var cfg: Modules.collections[collectionKey] || ({})
    property var items: []
    property bool loading: false
    property bool loaded: false
    property date anchor: new Date()
    property string searchText: ""

    function canWrite(a) { return !a.admin || Api.isAdmin }

    function query() {
        var q = {}
        if (cfg.query) for (var k in cfg.query) q[k] = cfg.query[k]
        if (cfg.period === "month") q.month = Util.isoDate(anchor).substring(0, 7)
        if (cfg.period === "range") {
            q.from = Util.isoDate(new Date(anchor.getFullYear(), anchor.getMonth(), 1))
            q.to = Util.isoDate(new Date(anchor.getFullYear(), anchor.getMonth() + 1, 0))
        }
        if (cfg.search && searchText.length > 1) q[cfg.search] = searchText
        return q
    }

    function reload() {
        if (!cfg.list) { loaded = true; return }
        loading = true
        Api.get(Util.fillPath(cfg.list, { parent: parentId }), query(), function (d) {
            loading = false
            loaded = true
            var list = Util.listOf(d, cfg.listKey)
            if (!cfg.search || searchText.length < 2) { page.items = list; return }
            page.items = list
        }, function (msg) { loading = false; loaded = true; Api.error(msg) })
    }

    function titleOf(it) { return Api.seedLabel(cfg.titleField && !Util.isEmpty(it[cfg.titleField]) ? String(it[cfg.titleField]) : Util.guessTitle(it)) }
    function subtitleOf(it) {
        if (!cfg.subtitleFields) return Util.guessSubtitle(it)
        var parts = []
        for (var i = 0; i < cfg.subtitleFields.length; i++) {
            var k = cfg.subtitleFields[i]
            var v = it[k]
            if (Util.isEmpty(v) || typeof v === "object") continue
            if (typeof v === "boolean") v = v ? qsTranslate("Modules", k) : ""
            else if (/(_at|_date|^date$|_on$)/.test(k)) v = Util.formatDateTime(v)
            else v = Api.seedLabel(String(v))
            if (v !== "") parts.push(v)
        }
        return parts.join(" · ")
    }

    Component.onCompleted: reload()
    Connections {
        target: Api
        onDataChanged: if (page.status !== PageStatus.Active) page.reload()
    }

    ActionRunner { id: runner; remorseHost: page }

    SilicaListView {
        id: view
        anchors.fill: parent
        model: page.items

        header: Column {
            width: view.width
            PageHeader {
                title: qsTranslate("Modules", page.cfg.title || page.collectionKey)
                description: page.cfg.period ? Qt.formatDate(page.anchor, "MMMM yyyy") : page.parentTitle
            }
            SearchField {
                width: parent.width
                visible: !!page.cfg.search
                placeholderText: qsTr("Search")
                onTextChanged: { page.searchText = text; searchTimer.restart() }
            }
            Label {
                visible: !page.cfg.list
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * x
                wrapMode: Text.Wrap
                color: Theme.secondaryHighlightColor
                text: qsTr("Use the pull-down menu to add a new entry.")
            }
        }

        PullDownMenu {
            busy: page.loading
            Repeater {
                model: page.cfg.children || []
                MenuItem {
                    visible: !!modelData.global
                    text: qsTranslate("Modules", modelData.title)
                    onClicked: pageStack.push(Qt.resolvedUrl("CollectionPage.qml"), { collectionKey: modelData.collection, parentId: page.parentId })
                }
            }
            Repeater {
                model: page.cfg.extraViews || []
                MenuItem {
                    text: qsTranslate("Modules", modelData.title)
                    onClicked: pageStack.push(Qt.resolvedUrl("DataPage.qml"), {
                        title: qsTranslate("Modules", modelData.title),
                        path: Util.fillPath(modelData.path, { parent: page.parentId }),
                        period: modelData.period || ""
                    })
                }
            }
            Repeater {
                model: page.cfg.listActions || []
                MenuItem {
                    visible: page.canWrite(modelData)
                    text: qsTranslate("Modules", modelData.label)
                    onClicked: runner.run(modelData, null, page.parentId, page.reload)
                }
            }
            MenuItem {
                visible: !!page.cfg.period
                text: qsTr("Previous month")
                onClicked: { page.anchor = Util.addMonths(page.anchor, -1); page.reload() }
            }
            MenuItem {
                visible: !!page.cfg.period
                text: qsTr("Next month")
                onClicked: { page.anchor = Util.addMonths(page.anchor, 1); page.reload() }
            }
            MenuItem {
                visible: !!page.cfg.create
                text: qsTr("Add")
                onClicked: runner.create(page.cfg, page.parentId, page.reload)
            }
        }
        PushUpMenu {
            visible: !!page.cfg.list
            MenuItem { text: qsTr("Refresh"); onClicked: page.reload() }
        }

        delegate: ListItem {
            id: item
            property var rec: modelData
            contentHeight: Math.max(Theme.itemSizeMedium, col.height + 2 * Theme.paddingSmall)
            menu: (page.cfg.update || page.cfg.remove || page.cfg.itemActions) ? contextMenu : null

            function remorseDelete(fn) { remorseAction(qsTr("Deleting"), fn) }

            Rectangle {
                visible: !!item.rec.color
                anchors { left: parent.left; top: parent.top; bottom: parent.bottom; margins: Theme.paddingSmall }
                width: Theme.paddingSmall
                radius: width / 2
                color: item.rec.color || "transparent"
            }
            Column {
                id: col
                anchors { left: parent.left; right: parent.right; margins: Theme.horizontalPageMargin; verticalCenter: parent.verticalCenter }
                Label {
                    width: parent.width
                    text: page.titleOf(item.rec)
                    truncationMode: TruncationMode.Fade
                    color: item.highlighted ? Theme.highlightColor : Theme.primaryColor
                }
                Label {
                    width: parent.width
                    text: page.subtitleOf(item.rec)
                    visible: text !== ""
                    truncationMode: TruncationMode.Fade
                    font.pixelSize: Theme.fontSizeExtraSmall
                    color: item.highlighted ? Theme.secondaryHighlightColor : Theme.secondaryColor
                }
            }
            onClicked: pageStack.push(Qt.resolvedUrl("ItemPage.qml"), { collectionKey: page.collectionKey, record: item.rec, parentId: page.parentId })

            Component {
                id: contextMenu
                ContextMenu {
                    MenuItem {
                        visible: !!page.cfg.update
                        text: qsTr("Edit")
                        onClicked: runner.edit(page.cfg, item.rec, page.parentId, page.reload)
                    }
                    Repeater {
                        model: page.cfg.itemActions || []
                        MenuItem {
                            visible: page.canWrite(modelData)
                            text: qsTranslate("Modules", modelData.label)
                            onClicked: runner.run(modelData, item.rec, page.parentId, page.reload)
                        }
                    }
                    MenuItem {
                        visible: !!page.cfg.remove
                        text: qsTr("Delete")
                        onClicked: runner.remove(page.cfg, item.rec, page.parentId, item, page.reload)
                    }
                }
            }
        }

        ViewPlaceholder {
            enabled: page.loaded && !page.loading && page.items.length === 0 && !!page.cfg.list
            text: qsTr("Nothing here yet")
            hintText: page.cfg.create ? qsTr("Pull down to add") : ""
        }
        VerticalScrollDecorator { }
    }

    Timer { id: searchTimer; interval: 400; onTriggered: page.reload() }
    BusyIndicator { anchors.centerIn: parent; size: BusyIndicatorSize.Large; running: page.loading && !page.loaded }
}
