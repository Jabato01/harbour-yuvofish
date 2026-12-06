import QtQuick 2.0
import Sailfish.Silica 1.0
import harbour.yuvofish 1.0
import "../components"
import "../js/Util.js" as Util

// Server, household settings and administration.
Page {
    id: page

    function link(title, target, props) {
        pageStack.push(Qt.resolvedUrl(target), props || {})
    }

    function editPreferences() {
        Api.get("/api/v1/preferences", null, function (d) {
            var prefs = Util.unwrap(d) || {}
            // Read-only views the server ignores on write.
            var editable = Util.clone(prefs)
            var drop = ["language_effective", "language_auto", "weather_source", "timezone_effective", "health_cycle_effective",
                        "screensaver_enabled", "dashboard_widgets_default", "holiday_last_sync"]
            for (var i = 0; i < drop.length; i++) delete editable[drop[i]]
            var dlg = pageStack.push(Qt.resolvedUrl("JsonEditDialog.qml"), {
                title: qsTr("Household settings"), value: editable,
                hint: qsTr("Change the values you need; unknown or read-only keys are ignored by the server. Some keys are for administrators only.")
            })
            dlg.accepted.connect(function () {
                Api.put("/api/v1/preferences", dlg.body, function () { Api.info(qsTr("Saved")); Api.loadPreferences() })
            })
        })
    }

    SilicaFlickable {
        anchors.fill: parent
        contentHeight: column.height + Theme.paddingLarge

        PullDownMenu {
            MenuItem { text: qsTr("About"); onClicked: pageStack.push(Qt.resolvedUrl("AboutPage.qml")) }
        }

        Column {
            id: column
            width: parent.width
            PageHeader { title: qsTr("Settings") }

            SectionHeader { text: qsTr("Server") }
            DetailItem { label: qsTr("Address"); value: client.serverUrl }
            DetailItem { label: qsTr("Yuvomi version"); value: Api.version ? Api.version.version || "" : "" }
            DetailItem { label: qsTr("App version"); value: client.appVersion }

            SectionHeader { text: qsTr("Household") }
            Repeater {
                model: [
                    { title: qsTr("Household settings"), fn: "prefs" },
                    { title: qsTr("Module switches and dashboard"), fn: "prefs" },
                    { title: qsTr("Family & users"), page: "UsersPage.qml" },
                    { title: qsTr("Notification channels"), collection: "notificationChannels", admin: true },
                    { title: qsTr("Wall displays"), collection: "displays", admin: true },
                    { title: qsTr("Extension modules"), collection: "extensionModules", admin: true },
                    { title: qsTr("Backup"), page: "BackupPage.qml", admin: true },
                    { title: qsTr("System diagnostics"), data: "/api/v1/system/diagnostics", admin: true },
                    { title: qsTr("Changelog"), data: "/api/v1/changelog" },
                    { title: qsTr("API explorer"), page: "ApiExplorerPage.qml" }
                ]
                BackgroundItem {
                    visible: !modelData.admin || Api.isAdmin
                    height: visible ? Theme.itemSizeSmall : 0
                    Label {
                        anchors { left: parent.left; leftMargin: Theme.horizontalPageMargin; verticalCenter: parent.verticalCenter }
                        text: modelData.title
                        color: parent.highlighted ? Theme.highlightColor : Theme.primaryColor
                    }
                    onClicked: {
                        if (modelData.fn === "prefs") page.editPreferences()
                        else if (modelData.page) pageStack.push(Qt.resolvedUrl(modelData.page))
                        else if (modelData.collection) pageStack.push(Qt.resolvedUrl("CollectionPage.qml"), { collectionKey: modelData.collection })
                        else pageStack.push(Qt.resolvedUrl("DataPage.qml"), { title: modelData.title, path: modelData.data })
                    }
                }
            }

            SectionHeader { text: qsTr("This app") }
            BackgroundItem {
                height: Theme.itemSizeSmall
                Label {
                    anchors { left: parent.left; leftMargin: Theme.horizontalPageMargin; verticalCenter: parent.verticalCenter }
                    text: qsTr("Edit home screen")
                    color: parent.highlighted ? Theme.highlightColor : Theme.primaryColor
                }
                onClicked: pageStack.push(Qt.resolvedUrl("HomeEditPage.qml"))
            }
            TextSwitch {
                text: qsTr("Hide items in the basket")
                description: qsTr("On shopping lists, hide what is already ticked off.")
                checked: String(client.value("shopping/hideChecked", false)) === "true"
                onCheckedChanged: client.setValue("shopping/hideChecked", checked)
            }
            ButtonLayout {
                Button {
                    text: qsTr("Sign out")
                    onClicked: Remorse.popupAction(page, qsTr("Signing out"), function () {
                        Api.logout(function () {
                            pageStack.clear()
                            pageStack.push(Qt.resolvedUrl("LoginPage.qml"))
                        })
                    })
                }
            }
        }
        VerticalScrollDecorator { }
    }
}
