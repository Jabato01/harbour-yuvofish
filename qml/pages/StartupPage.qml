import QtQuick 2.0
import Sailfish.Silica 1.0
import harbour.yuvofish 1.0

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
            // Developer self-test: set "dev/selftest=true" in the settings file;
            // it runs once (Sailjail allows no extra command-line arguments).
            var selfTest = String(client.value("dev/selftest", "false")) === "true"
            if (ok && selfTest) {
                client.setValue("dev/selftest", "false")
                pageStack.replace(Qt.resolvedUrl("SelfTestPage.qml"), {}, PageStackAction.Immediate)
            }
            else if (ok)
                pageStack.replace(Qt.resolvedUrl("MainPage.qml"), {}, PageStackAction.Immediate)
            else if (networkError)
                page.problem = networkError
            else
                pageStack.replace(Qt.resolvedUrl("LoginPage.qml"), {}, PageStackAction.Immediate)
        })
    }

    // pageStack refuses to replace a page that is still being pushed, and
    // replacing it from inside its own status change is a binding loop: wait
    // until the initial page is on screen, then let the event loop run once.
    property bool started: false
    onStatusChanged: {
        if (status === PageStatus.Active && !started) {
            started = true
            startTimer.start()
        }
    }
    Timer {
        id: startTimer
        interval: 1
        onTriggered: page.attempt()
    }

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
