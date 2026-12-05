import QtQuick 2.0
import Sailfish.Silica 1.0
import harbour.yuvofish 1.0
import "pages"
import "components"

ApplicationWindow {
    id: app

    initialPage: Component { StartupPage { } }
    cover: Qt.resolvedUrl("cover/CoverPage.qml")
    allowedOrientations: defaultAllowedOrientations
    // Text from the server (notes, titles, comments) is shown as plain text:
    // no HTML, so no remote images or links smuggled into a label.
    _defaultLabelFormat: Text.PlainText
    _defaultPageOrientations: defaultAllowedOrientations

    function showError(message) { banner.show(message, true) }
    function showInfo(message) { banner.show(message, false) }

    function goToLogin() {
        pageStack.clear()
        pageStack.push(Qt.resolvedUrl("pages/LoginPage.qml"), {}, PageStackAction.Immediate)
    }

    Connections {
        target: Api
        onErrorOccurred: app.showError(message)
        onInfoMessage: app.showInfo(message)
        onSessionLost: {
            app.showError(qsTr("Your session has ended. Please sign in again."))
            app.goToLogin()
        }
    }

    Banner { id: banner }
}
