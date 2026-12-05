import QtQuick 2.0
import Sailfish.Silica 1.0
import harbour.yuvomi 1.0

// Decides at start whether the saved sign-in still works.
Page {
    id: page
    property string problem: ""

    function attempt() {
        problem = ""
        if (!client.serverUrl) {
            pageStack.replace(Qt.resolvedUrl("LoginPage.qml"), {}, PageStackAction.Immediate)
            return
        }
        Api.loadVersion()
        Api.restore(function (ok, networkError) {
            if (ok)
                pageStack.replace(Qt.resolvedUrl("MainPage.qml"), {}, PageStackAction.Immediate)
            else if (networkError)
                page.problem = networkError
            else
                pageStack.replace(Qt.resolvedUrl("LoginPage.qml"), {}, PageStackAction.Immediate)
        })
    }

    Component.onCompleted: attempt()

    SilicaFlickable {
        anchors.fill: parent
        PullDownMenu {
            visible: page.problem !== ""
            MenuItem {
                text: qsTr("Change server or account")
                onClicked: pageStack.replace(Qt.resolvedUrl("LoginPage.qml"))
            }
            MenuItem {
                text: qsTr("Try again")
                onClicked: page.attempt()
            }
        }
        ViewPlaceholder {
            enabled: page.problem !== ""
            text: qsTr("Cannot reach Yuvomi")
            hintText: page.problem + "\n" + client.serverUrl
        }
    }
    BusyIndicator {
        anchors.centerIn: parent
        size: BusyIndicatorSize.Large
        running: page.problem === ""
    }
}
