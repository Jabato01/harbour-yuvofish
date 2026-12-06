import QtQuick 2.0
import Sailfish.Silica 1.0
import harbour.yuvofish 1.0
import "../components"
import "../js/Home.js" as Home
import "../js/Modules.js" as Modules

// Edit the home screen: show or hide its blocks and modules, and move them
// up or down. Saved on the phone at once; the home screen follows.
Page {
    id: page
    property var blocks: []
    property var modules: []

    function load() {
        blocks = Home.arrange(Home.BLOCKS, client.value("home/blocks", ""))
        modules = Home.arrange(Home.moduleIds(Modules.modules), client.value("home/modules", ""))
    }

    function save() {
        client.setValue("home/blocks", Home.serialize(blocks))
        client.setValue("home/modules", Home.serialize(modules))
    }

    function setList(which, list) {
        if (which === "blocks") blocks = list
        else modules = list
        save()
    }

    function toggled(which, index) {
        var list = (which === "blocks" ? blocks : modules).slice(0)
        list[index] = { id: list[index].id, shown: !list[index].shown }
        setList(which, list)
    }

    function move(which, index, delta) {
        setList(which, Home.moved(which === "blocks" ? blocks : modules, index, delta))
    }

    function blockTitle(id) {
        switch (id) {
        case "events": return qsTr("Coming up")
        case "tasks": return qsTr("Urgent tasks")
        case "meals": return qsTr("Today's meals")
        case "shopping": return qsTr("Shopping")
        case "birthdays": return qsTr("Birthdays")
        case "modules": return qsTr("Modules")
        }
        return id
    }

    function moduleOf(id) {
        for (var i = 0; i < Modules.modules.length; i++)
            if (Home.moduleId(Modules.modules[i]) === id) return Modules.modules[i]
        return null
    }

    Component.onCompleted: load()

    SilicaFlickable {
        anchors.fill: parent
        contentHeight: column.height + Theme.paddingLarge

        PullDownMenu {
            MenuItem {
                text: qsTr("Restore the default layout")
                onClicked: Remorse.popupAction(page, qsTr("Restoring"), function () {
                    client.setValue("home/blocks", "")
                    client.setValue("home/modules", "")
                    page.load()
                })
            }
        }

        Column {
            id: column
            width: parent.width

            PageHeader { title: qsTr("Edit home screen") }

            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * Theme.horizontalPageMargin
                wrapMode: Text.Wrap
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.secondaryHighlightColor
                text: qsTr("Switch sections on or off and move them with the arrows. This layout is kept on this phone only.")
            }

            SectionHeader { text: qsTr("Sections") }
            Repeater {
                model: page.blocks
                LayoutRow {
                    rowIndex: index
                    count: page.blocks.length
                    shown: modelData.shown
                    title: page.blockTitle(modelData.id)
                    // Without the module grid nothing else would open the modules.
                    canHide: modelData.id !== "modules"
                    note: canHide ? "" : qsTr("Always shown")
                    onToggled: page.toggled("blocks", index)
                    onMoved: page.move("blocks", index, delta)
                }
            }

            SectionHeader { text: qsTr("Modules") }
            Repeater {
                model: page.modules
                LayoutRow {
                    property var mod: page.moduleOf(modelData.id)
                    rowIndex: index
                    count: page.modules.length
                    shown: modelData.shown
                    onToggled: page.toggled("modules", index)
                    onMoved: page.move("modules", index, delta)
                    title: mod ? qsTranslate("Modules", mod.title) : modelData.id
                    note: mod && mod.key && !Api.moduleEnabled(mod.key) ? qsTr("Switched off on the server: not shown") : ""
                }
            }
        }
        VerticalScrollDecorator { }
    }
}
