/*
 * Network security tests for YuvoFish, run on the device against
 * tools/nettest/server.py (own server: https://localhost:18443 with a
 * self-signed certificate; another host: http://127.0.0.1:18445).
 *
 *   HOME=/tmp/nettest-home ./nettest phase1     # server.py --cert a
 *   HOME=/tmp/nettest-home ./nettest phase2     # server.py restarted with --cert b
 *
 * Exit status 0 when every check passed. Afterwards server.py's output must
 * show no request to "other-http": blocked requests never leave the phone.
 */
#include "networkfactory.h"
#include "yuvomiclient.h"

#include <QCoreApplication>
#include <QEventLoop>
#include <QJSEngine>
#include <QJsonDocument>
#include <QJsonObject>
#include <QNetworkReply>
#include <QSettings>
#include <QTimer>
#include <cstdio>

static const QString kOwn = QStringLiteral("https://localhost:18443");
static const QString kOtherHttp = QStringLiteral("http://127.0.0.1:18445");
static const QString kOtherHttpsSameCert = QStringLiteral("https://127.0.0.1:18443");
static int g_failed = 0, g_passed = 0;

static void check(bool ok, const char *what, const QString &detail = QString())
{
    printf("%s  %s%s\n", ok ? "PASS" : "FAIL", what, detail.isEmpty() ? "" : qPrintable("  [" + detail + "]"));
    fflush(stdout);
    ok ? ++g_passed : ++g_failed;
}

class Sink : public QObject
{
    Q_OBJECT
public:
    int status = -1;
    QString body, error;
    QEventLoop loop;
    Q_INVOKABLE void done(int s, const QString &b, const QString &e) { status = s; body = b; error = e; loop.quit(); }
};

struct Answer { int status; QJsonObject seen; QString error; };

static Answer call(QJSEngine &js, YuvomiClient &client, const QString &method, const QString &path, const QString &body = QString())
{
    Sink sink;
    js.globalObject().setProperty(QStringLiteral("sink"), js.newQObject(&sink));
    QJSValue cb = js.evaluate(QStringLiteral("(function (s, b, e) { sink.done(s, b, e) })"));
    client.request(method, path, body, cb);
    QTimer::singleShot(20000, &sink.loop, SLOT(quit()));
    sink.loop.exec();
    js.globalObject().deleteProperty(QStringLiteral("sink"));
    Answer a;
    a.status = sink.status;
    a.error = sink.error;
    a.seen = QJsonDocument::fromJson(sink.body.toUtf8()).object().value(QStringLiteral("data")).toObject();
    return a;
}

static Answer viaImageManager(const QString &url)
{
    // The manager QML uses for images and other network access.
    YuvomiNetworkManager nam;
    QNetworkReply *r = nam.get(QNetworkRequest(QUrl(url)));
    QEventLoop loop;
    QObject::connect(r, &QNetworkReply::finished, &loop, &QEventLoop::quit);
    QTimer::singleShot(20000, &loop, SLOT(quit()));
    loop.exec();
    Answer a;
    a.status = r->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt();
    a.error = r->errorString();
    a.seen = QJsonDocument::fromJson(r->readAll()).object().value(QStringLiteral("data")).toObject();
    r->deleteLater();
    return a;
}

static QString describe(const Answer &a)
{
    return QStringLiteral("status %1, auth %2, csrf %3, cookie %4 %5").arg(a.status)
            .arg(a.seen.value(QStringLiteral("auth")).toBool()).arg(a.seen.value(QStringLiteral("csrf")).toBool())
            .arg(a.seen.value(QStringLiteral("cookie")).toBool()).arg(a.error);
}

static void phase1(QJSEngine &js, YuvomiClient &client)
{
    // Address policy.
    check(!client.urlProblem(QStringLiteral("http://example.com")).isEmpty(), "http on the internet is refused");
    check(!client.urlProblem(QStringLiteral("http://yuvomi.example.org")).isEmpty(), "http to a public name is refused");
    check(client.urlProblem(QStringLiteral("http://192.168.0.10:3000")).isEmpty(), "http on the local network is allowed");
    check(client.urlProblem(QStringLiteral("https://example.com")).isEmpty(), "https is allowed");
    check(client.urlProblem(QStringLiteral("yuvomi.example.org")).isEmpty(), "an address without scheme becomes https");
    check(!client.urlProblem(QStringLiteral("ftp://example.com")).isEmpty(), "other schemes are refused");
    check(!client.urlProblem(QStringLiteral("javascript:alert(1)")).isEmpty(), "javascript: is refused");

    // TLS without the switch: a self-signed certificate is refused.
    client.configure(kOwn, false);
    client.setCredential(QStringLiteral("token"), QStringLiteral("yuvomi_TESTTOKEN_not_real"));
    Answer a = call(js, client, QStringLiteral("GET"), QStringLiteral("/api/v1/echo"));
    check(a.status == 0, "self-signed certificate refused when the switch is off", describe(a));

    // With the switch: accepted and pinned.
    client.configure(kOwn, true);
    client.setCredential(QStringLiteral("token"), QStringLiteral("yuvomi_TESTTOKEN_not_real"));
    a = call(js, client, QStringLiteral("GET"), QStringLiteral("/api/v1/echo"));
    check(a.status == 200 && a.seen.value(QStringLiteral("auth")).toBool(), "own server gets the token", describe(a));
    QSettings settings(QStringLiteral("harbour-yuvofish"), QStringLiteral("harbour-yuvofish"));
    check(!settings.value(QStringLiteral("server/pinnedCertificate")).toByteArray().isEmpty(), "certificate pinned on first use");
    check(!settings.contains(QStringLiteral("auth/bearer")), "token not written to the settings file");

    // Another host: never the token.
    a = call(js, client, QStringLiteral("GET"), kOtherHttp + QStringLiteral("/api/v1/echo"));
    check(a.status == 0 && a.seen.isEmpty(), "a request to another host is blocked", describe(a));
    a = call(js, client, QStringLiteral("POST"), kOtherHttp + QStringLiteral("/api/v1/echo"), QStringLiteral("{}"));
    check(a.status == 0 && a.seen.isEmpty(), "a POST to another host is blocked", describe(a));
    a = call(js, client, QStringLiteral("GET"), kOtherHttpsSameCert + QStringLiteral("/api/v1/echo"));
    check(a.status == 0 && a.seen.isEmpty(), "the same server under another name is blocked", describe(a));
    a = viaImageManager(kOtherHttp + QStringLiteral("/image.png"));
    check(a.status == 0 && a.seen.isEmpty(), "an image from another host is not fetched", describe(a));
    a = viaImageManager(QStringLiteral("ftp://127.0.0.1:18446/image.png"));
    check(a.status == 0 && a.error.contains(QStringLiteral("blocked")), "an ftp:// image is not fetched", describe(a));
    a = viaImageManager(kOwn + QStringLiteral("/api/v1/recipes/1/image"));
    check(a.status == 200 && a.seen.value(QStringLiteral("auth")).toBool(), "image from own server gets the token", describe(a));

    // Session mode: cookie and CSRF token only to the own server.
    client.setCredential(QStringLiteral("session"), QString());
    a = call(js, client, QStringLiteral("GET"), QStringLiteral("/set-cookie"));
    check(a.status == 200 && !a.seen.value(QStringLiteral("auth")).toBool(), "session mode sends no bearer", describe(a));
    client.setCsrfToken(QStringLiteral("csrf-test"));
    a = call(js, client, QStringLiteral("POST"), QStringLiteral("/api/v1/echo"), QStringLiteral("{}"));
    check(a.status == 200 && a.seen.value(QStringLiteral("cookie")).toBool() && a.seen.value(QStringLiteral("csrf")).toBool(),
          "own server gets session cookie and CSRF token", describe(a));
    a = call(js, client, QStringLiteral("POST"), kOtherHttp + QStringLiteral("/api/v1/echo"), QStringLiteral("{}"));
    check(a.status == 0 && a.seen.isEmpty(), "in session mode another host is blocked too", describe(a));

    // Sign-out forgets everything.
    client.clearCredentials();
    a = call(js, client, QStringLiteral("GET"), QStringLiteral("/api/v1/echo"));
    check(a.status == 200 && !a.seen.value(QStringLiteral("cookie")).toBool() && !a.seen.value(QStringLiteral("auth")).toBool(),
          "after sign-out no cookie or token is sent", describe(a));
}

static void phase2(QJSEngine &js, YuvomiClient &client)
{
    // The server now shows a different certificate (as a stranger in the middle would).
    Answer a = call(js, client, QStringLiteral("GET"), QStringLiteral("/api/v1/echo"));
    check(a.status == 0, "a different certificate is refused (pin)", describe(a));
    a = viaImageManager(kOwn + QStringLiteral("/api/v1/echo"));
    check(a.status == 0, "the image manager refuses it too", describe(a));
    // Turning the switch off and on again accepts the new certificate deliberately.
    client.configure(kOwn, false);
    client.configure(kOwn, true);
    a = call(js, client, QStringLiteral("GET"), QStringLiteral("/api/v1/echo"));
    check(a.status == 200, "re-enabling the switch pins the new certificate", describe(a));
}

int main(int argc, char *argv[])
{
    QCoreApplication app(argc, argv);
    app.setOrganizationName(QStringLiteral("harbour-yuvofish"));
    app.setApplicationName(QStringLiteral("harbour-yuvofish"));
    if (!qgetenv("HOME").startsWith("/tmp/")) {
        printf("Run with HOME=/tmp/... so the app's real settings are not touched\n");
        return 2;
    }
    QJSEngine js;
    YuvomiClient client;
    const QString phase = argc > 1 ? QString::fromLocal8Bit(argv[1]) : QStringLiteral("phase1");
    if (phase == QLatin1String("phase2"))
        phase2(js, client);
    else
        phase1(js, client);
    printf("%d passed, %d failed\n", g_passed, g_failed);
    return g_failed ? 1 : 0;
}

#include "main.moc"
