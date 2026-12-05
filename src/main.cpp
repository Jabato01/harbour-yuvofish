#include <sailfishapp.h>

#include <QGuiApplication>
#include <QQmlContext>
#include <QQmlEngine>
#include <QQuickView>
#include <QScopedPointer>
#include <QtQml>

#include "networkfactory.h"
#include "yuvomiclient.h"

int main(int argc, char *argv[])
{
    QScopedPointer<QGuiApplication> app(SailfishApp::application(argc, argv));
    app->setOrganizationName(QStringLiteral("harbour-yuvofish"));
    app->setApplicationName(QStringLiteral("harbour-yuvofish"));

    QScopedPointer<QQuickView> view(SailfishApp::createView());

    // Images and other QML network access share the client's cookies and
    // credential, so avatars and recipe pictures load like API calls.
    YuvomiNetworkFactory factory;
    view->engine()->setNetworkAccessManagerFactory(&factory);

    YuvomiClient client;
    view->rootContext()->setContextProperty(QStringLiteral("client"), &client);

    qmlRegisterSingletonType(SailfishApp::pathTo(QStringLiteral("qml/services/Api.qml")),
                             "harbour.yuvofish", 1, 0, "Api");

    view->setSource(SailfishApp::pathToMainQml());
    view->show();
    return app->exec();
}
