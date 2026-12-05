#include <QDirIterator>
#include <QGuiApplication>
#include <QQmlComponent>
#include <QQmlContext>
#include <QQmlEngine>
#include <QtQml>
#include <cstdio>

// Stands in for the C++ client so bindings to `client` compile.
class FakeClient : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QString serverUrl READ empty CONSTANT)
    Q_PROPERTY(QString authMode READ empty CONSTANT)
    Q_PROPERTY(QString appVersion READ empty CONSTANT)
    Q_PROPERTY(bool ignoreSslErrors READ no CONSTANT)
    Q_PROPERTY(bool hasBearer READ no CONSTANT)
    Q_PROPERTY(int pending READ zero CONSTANT)
    Q_PROPERTY(bool secureStorage READ no CONSTANT)
public:
    Q_INVOKABLE QString urlProblem(const QString &) const { return QString(); }
    QString empty() const { return QString(); }
    bool no() const { return false; }
    int zero() const { return 0; }
};

int main(int argc, char *argv[])
{
    QGuiApplication app(argc, argv);
    const QString root = argc > 1 ? QString::fromLocal8Bit(argv[1]) : QStringLiteral("/usr/share/harbour-yuvofish/qml");
    QQmlEngine engine;
    FakeClient client;
    engine.rootContext()->setContextProperty(QStringLiteral("client"), &client);
    qmlRegisterSingletonType(QUrl::fromLocalFile(root + QStringLiteral("/services/Api.qml")),
                             "harbour.yuvofish", 1, 0, "Api");
    int bad = 0, total = 0;
    QDirIterator it(root, QStringList() << QStringLiteral("*.qml"), QDir::Files, QDirIterator::Subdirectories);
    while (it.hasNext()) {
        const QString file = it.next();
        if (file.endsWith(QLatin1String("/services/Api.qml")))
            continue;
        ++total;
        QQmlComponent c(&engine, QUrl::fromLocalFile(file));
        while (c.isLoading())
            app.processEvents();
        if (c.isError()) {
            ++bad;
            foreach (const QQmlError &e, c.errors())
                printf("ERROR %s\n", qPrintable(e.toString()));
        }
    }
    // The singleton itself: instantiate it through a tiny component.
    QQmlComponent s(&engine);
    s.setData("import QtQuick 2.0\nimport harbour.yuvofish 1.0\nQtObject { property var a: Api.signedIn }", QUrl());
    QObject *o = s.create();
    if (!o) {
        ++bad;
        foreach (const QQmlError &e, s.errors())
            printf("ERROR %s\n", qPrintable(e.toString()));
    }
    printf("%d of %d files failed\n", bad, total + 1);
    return bad ? 1 : 0;
}

#include "main.moc"
