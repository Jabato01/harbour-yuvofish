#include "yuvomiclient.h"
#include "cookiestore.h"
#include "networkfactory.h"
#include "secretstore.h"

#include <QBuffer>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QHostAddress>
#include <QJsonDocument>
#include <QJsonObject>
#include <QLocale>
#include <QMimeDatabase>
#include <QNetworkReply>
#include <QNetworkRequest>
#include <QStandardPaths>
#include <QTimer>
#include <QTimeZone>
#include <QUuid>

#ifndef APP_VERSION
#define APP_VERSION "0.0.0"
#endif

static const int kTimeoutMs = 45000;

YuvomiClient::YuvomiClient(QObject *parent)
    : QObject(parent)
    , m_nam(new YuvomiNetworkManager(this))
    , m_settings(QStringLiteral("harbour-yuvofish"), QStringLiteral("harbour-yuvofish"))
    , m_ignoreSsl(false)
    , m_pending(0)
{
    m_server = m_settings.value(QStringLiteral("server/url")).toString();
    m_ignoreSsl = m_settings.value(QStringLiteral("server/ignoreSsl"), false).toBool();
    m_authMode = m_settings.value(QStringLiteral("auth/mode"), QStringLiteral("session")).toString();
    SecretStore *secrets = SecretStore::instance();
    m_bearer = secrets->read(QStringLiteral("bearer"));
    // Versions before 0.1.0-2 kept the bearer in the settings file in plain
    // text: move it into the secret store and remove it from the file.
    if (m_settings.contains(QStringLiteral("auth/bearer"))) {
        const QByteArray legacy = m_settings.value(QStringLiteral("auth/bearer")).toByteArray();
        if (m_bearer.isEmpty())
            m_bearer = legacy;
        secrets->store(QStringLiteral("bearer"), m_bearer);
        m_settings.remove(QStringLiteral("auth/bearer"));
        m_settings.sync();
    }
    applyNetworkSettings();
}

QString YuvomiClient::appVersion() const
{
    return QStringLiteral(APP_VERSION);
}

void YuvomiClient::applyNetworkSettings()
{
    NetworkSettings::instance()->set(QUrl(m_server),
                                     m_authMode == QLatin1String("session") ? QByteArray() : m_bearer,
                                     m_ignoreSsl);
}

void YuvomiClient::configure(const QString &serverUrl, bool ignoreSslErrors)
{
    QString url = serverUrl.trimmed();
    if (!url.isEmpty() && !url.contains(QStringLiteral("://")))
        url.prepend(QStringLiteral("https://"));
    while (url.endsWith(QLatin1Char('/')))
        url.chop(1);
    const bool serverChanged = url != m_server;
    if (serverChanged) {
        clearCredentials();
        m_server = url;
    }
    // A pinned certificate belongs to one server and one choice of the switch.
    if (serverChanged || ignoreSslErrors != m_ignoreSsl || !ignoreSslErrors)
        m_settings.remove(QStringLiteral("server/pinnedCertificate"));
    m_ignoreSsl = ignoreSslErrors;
    m_settings.setValue(QStringLiteral("server/url"), m_server);
    m_settings.setValue(QStringLiteral("server/ignoreSsl"), m_ignoreSsl);
    applyNetworkSettings();
    emit configChanged();
}

void YuvomiClient::setCredential(const QString &mode, const QString &bearer)
{
    m_authMode = mode;
    m_bearer = bearer.toUtf8();
    m_settings.setValue(QStringLiteral("auth/mode"), m_authMode);
    m_settings.sync();
    // Kept only in memory when the secret store is not available.
    SecretStore::instance()->store(QStringLiteral("bearer"), m_bearer);
    applyNetworkSettings();
    emit configChanged();
}

void YuvomiClient::setCsrfToken(const QString &token)
{
    if (!token.isEmpty())
        m_csrf = token.toUtf8();
}

void YuvomiClient::clearCredentials()
{
    m_csrf.clear();
    m_bearer.clear();
    m_authMode = QStringLiteral("session");
    SecretStore::instance()->remove(QStringLiteral("bearer"));
    m_settings.setValue(QStringLiteral("auth/mode"), m_authMode);
    m_settings.sync();
    CookieStore::instance()->clear();
    applyNetworkSettings();
    emit configChanged();
}

bool YuvomiClient::isStateChanging(const QString &method)
{
    const QString m = method.toUpper();
    return m != QLatin1String("GET") && m != QLatin1String("HEAD") && m != QLatin1String("OPTIONS");
}

bool YuvomiClient::secureStorage() const
{
    return SecretStore::instance()->available();
}

static bool isPrivateHost(const QString &host)
{
    const QString h = host.toLower();
    if (h == QLatin1String("localhost") || h.endsWith(QLatin1String(".local")) || h.endsWith(QLatin1String(".lan"))
            || h.endsWith(QLatin1String(".home.arpa")) || h.endsWith(QLatin1String(".internal")))
        return true;
    QHostAddress a;
    if (!a.setAddress(h))
        return false;
    return a.isLoopback()
            || a.isInSubnet(QHostAddress(QStringLiteral("10.0.0.0")), 8)
            || a.isInSubnet(QHostAddress(QStringLiteral("172.16.0.0")), 12)
            || a.isInSubnet(QHostAddress(QStringLiteral("192.168.0.0")), 16)
            || a.isInSubnet(QHostAddress(QStringLiteral("100.64.0.0")), 10)   // Tailscale/Headscale
            || a.isInSubnet(QHostAddress(QStringLiteral("fc00::")), 7);
}

QString YuvomiClient::urlProblem(const QString &serverUrl) const
{
    QString s = serverUrl.trimmed();
    if (!s.contains(QStringLiteral("://")))
        s.prepend(QStringLiteral("https://"));
    const QUrl url(s);
    if (!url.isValid() || url.host().isEmpty())
        return tr("This is not a valid address");
    if (url.scheme() == QLatin1String("https"))
        return QString();
    if (url.scheme() != QLatin1String("http"))
        return tr("The address must start with https://");
    if (!isPrivateHost(url.host()))
        return tr("Over the internet the address must use https://; with http:// your password and token would travel unencrypted");
    return QString();
}

QString YuvomiClient::absoluteUrl(const QString &path) const
{
    if (path.isEmpty())
        return QString();
    if (path.startsWith(QLatin1String("http://")) || path.startsWith(QLatin1String("https://"))
            || path.startsWith(QLatin1String("data:")))
        return path;
    return m_server + (path.startsWith(QLatin1Char('/')) ? path : QLatin1Char('/') + path);
}

int YuvomiClient::request(const QString &method, const QString &path,
                          const QString &jsonBody, const QJSValue &callback)
{
    Call call;
    call.method = method.toUpper();
    call.path = path;
    call.body = jsonBody.toUtf8();
    call.callback = callback;
    call.retried = false;
    // POSTs under /api/v1 (outside /auth) accept an Idempotency-Key: a retry
    // after a dropped mobile connection then cannot create a second record.
    if (call.method == QLatin1String("POST") && path.startsWith(QLatin1String("/api/v1/"))
            && !path.startsWith(QLatin1String("/api/v1/auth/")))
        call.idempotencyKey = QUuid::createUuid().toString().mid(1, 36).toLatin1();
    send(call);
    return m_pending;
}

QNetworkReply *YuvomiClient::startRequest(const Call &call)
{
    QNetworkRequest req(QUrl(absoluteUrl(call.path)));
    req.setRawHeader("Accept", "application/json");
    req.setRawHeader("Accept-Language", QLocale::system().name().left(2).toLatin1());
    req.setRawHeader("X-Requested-With", "harbour-yuvofish");
    req.setAttribute(QNetworkRequest::FollowRedirectsAttribute, false);
    if (!call.body.isEmpty())
        req.setHeader(QNetworkRequest::ContentTypeHeader, QStringLiteral("application/json"));
    // Credentials go to our own server only, never to another address a
    // record or the API explorer might hand us.
    const bool ownServer = NetworkSettings::instance()->isServerUrl(req.url());
    if (ownServer && m_authMode == QLatin1String("session")) {
        if (isStateChanging(call.method) && !m_csrf.isEmpty())
            req.setRawHeader("X-CSRF-Token", m_csrf);
    } else if (ownServer && !m_bearer.isEmpty()
               && !call.path.startsWith(QLatin1String("/api/v1/auth/devices/pair/redeem"))) {
        req.setRawHeader("Authorization", "Bearer " + m_bearer);
    }
    if (!call.idempotencyKey.isEmpty())
        req.setRawHeader("Idempotency-Key", call.idempotencyKey);

    if (call.method == QLatin1String("GET"))
        return m_nam->get(req);
    if (call.method == QLatin1String("DELETE") && call.body.isEmpty())
        return m_nam->deleteResource(req);
    if (call.method == QLatin1String("POST"))
        return m_nam->post(req, call.body);
    if (call.method == QLatin1String("PUT"))
        return m_nam->put(req, call.body);
    // Qt 5.6 has no sendCustomRequest(QByteArray) overload: hand it a buffer
    // that is deleted together with the reply.
    QBuffer *buffer = new QBuffer;
    buffer->setData(call.body);
    buffer->open(QIODevice::ReadOnly);
    QNetworkReply *reply = m_nam->sendCustomRequest(req, call.method.toLatin1(), buffer);
    buffer->setParent(reply);
    return reply;
}

void YuvomiClient::send(const Call &call)
{
    QString refusal;
    if (m_server.isEmpty())
        refusal = tr("No server configured");
    else if (!NetworkSettings::instance()->isServerUrl(QUrl(absoluteUrl(call.path))))
        refusal = tr("Only the configured server can be reached");
    if (!refusal.isEmpty()) {
        // Answer later, like a network reply, so callers never see the
        // callback run before request() returns.
        QJSValue cb = call.callback;
        QTimer::singleShot(0, this, [cb, refusal]() mutable {
            if (cb.isCallable())
                cb.call(QJSValueList() << 0 << QString() << refusal);
        });
        return;
    }
    QNetworkReply *reply = startRequest(call);
    m_replies.append(reply);
    ++m_pending;
    emit pendingChanged();

    QTimer *timer = new QTimer(reply);
    timer->setSingleShot(true);
    connect(timer, &QTimer::timeout, reply, &QNetworkReply::abort);
    timer->start(kTimeoutMs);

    connect(reply, &QNetworkReply::finished, this, [this, reply, call]() {
        finish(reply, call);
    });
}

void YuvomiClient::finish(QNetworkReply *reply, const Call &call)
{
    m_replies.removeAll(reply);
    --m_pending;
    emit pendingChanged();
    reply->deleteLater();

    const int status = reply->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt();
    const QByteArray body = reply->readAll();
    const QByteArray csrf = reply->rawHeader("X-CSRF-Token");
    if (!csrf.isEmpty())
        m_csrf = csrf;

    // The session's CSRF token went stale (for example after the server
    // restarted): fetch a fresh one through /auth/me and try once more.
    if (status == 403 && m_authMode == QLatin1String("session") && isStateChanging(call.method) && !call.retried) {
        const QJsonObject err = QJsonDocument::fromJson(body).object();
        const QString reason = err.value(QStringLiteral("reason")).toString();
        if (reason.isEmpty() || reason == QLatin1String("csrf_invalid")) {
            Call retry = call;
            retry.retried = true;
            Call me;
            me.method = QStringLiteral("GET");
            me.path = QStringLiteral("/api/v1/auth/me");
            me.retried = true;
            QNetworkReply *meReply = startRequest(me);
            m_replies.append(meReply);
            ++m_pending;
            emit pendingChanged();
            connect(meReply, &QNetworkReply::finished, this, [this, meReply, retry]() {
                m_replies.removeAll(meReply);
                --m_pending;
                emit pendingChanged();
                meReply->deleteLater();
                const QByteArray token = meReply->rawHeader("X-CSRF-Token");
                if (!token.isEmpty())
                    m_csrf = token;
                const QJsonObject me = QJsonDocument::fromJson(meReply->readAll()).object();
                const QString bodyToken = me.value(QStringLiteral("csrfToken")).toString();
                if (!bodyToken.isEmpty())
                    m_csrf = bodyToken.toUtf8();
                send(retry);
            });
            return;
        }
    }

    QString error;
    if (status == 0) {
        if (reply->error() == QNetworkReply::OperationCanceledError)
            error = tr("The server did not answer in time");
        else if (reply->error() == QNetworkReply::SslHandshakeFailedError)
            // Typically a network that intercepts the connection (a blocked
            // address, a captive portal) answers with its own certificate.
            error = tr("The connection is not secure: the certificate is not your server's. The network may be blocking or intercepting it; try another network.");
        else
            error = reply->errorString();
    } else if (status >= 400) {
        const QJsonObject err = QJsonDocument::fromJson(body).object();
        error = err.value(QStringLiteral("error")).toString();
        if (error.isEmpty())
            error = err.value(QStringLiteral("message")).toString();
        if (error.isEmpty())
            error = tr("HTTP error %1").arg(status);
    }

    if (status == 401 && !call.path.startsWith(QLatin1String("/api/v1/auth/login"))
            && !call.path.startsWith(QLatin1String("/api/v1/auth/2fa"))
            && !call.path.startsWith(QLatin1String("/api/v1/auth/devices/pair")))
        emit unauthorized();

    QJSValue cb = call.callback;
    if (cb.isCallable())
        cb.call(QJSValueList() << status << QString::fromUtf8(body) << error);
}

void YuvomiClient::download(const QString &path, const QString &fileName, const QJSValue &callback)
{
    Call call;
    call.method = QStringLiteral("GET");
    call.path = path;
    call.retried = true;
    QNetworkReply *reply = startRequest(call);
    m_replies.append(reply);
    ++m_pending;
    emit pendingChanged();
    // A large download (a backup) may take long: give up only when nothing
    // has arrived for a while.
    QTimer *stall = new QTimer(reply);
    stall->setSingleShot(true);
    connect(stall, &QTimer::timeout, reply, &QNetworkReply::abort);
    connect(reply, &QNetworkReply::downloadProgress, stall, [stall]() { stall->start(kTimeoutMs); });
    stall->start(kTimeoutMs);
    QJSValue cb = callback;
    connect(reply, &QNetworkReply::finished, this, [this, reply, fileName, cb]() mutable {
        m_replies.removeAll(reply);
        --m_pending;
        emit pendingChanged();
        reply->deleteLater();
        const int status = reply->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt();
        if (status < 200 || status >= 300) {
            if (cb.isCallable())
                cb.call(QJSValueList() << false << (status ? tr("HTTP error %1").arg(status) : reply->errorString()));
            return;
        }
        QString dir = QStandardPaths::writableLocation(QStandardPaths::DownloadLocation);
        QDir().mkpath(dir);
        QString safe = QFileInfo(fileName).fileName();
        if (safe.isEmpty())
            safe = QStringLiteral("yuvomi-download");
        QString target = dir + QLatin1Char('/') + safe;
        int n = 1;
        while (QFile::exists(target)) {
            QFileInfo fi(safe);
            target = dir + QLatin1Char('/') + fi.completeBaseName() + QStringLiteral(" (%1)").arg(n++)
                    + (fi.suffix().isEmpty() ? QString() : QLatin1Char('.') + fi.suffix());
        }
        QFile f(target);
        if (!f.open(QIODevice::WriteOnly)) {
            if (cb.isCallable())
                cb.call(QJSValueList() << false << f.errorString());
            return;
        }
        f.write(reply->readAll());
        f.close();
        if (cb.isCallable())
            cb.call(QJSValueList() << true << target);
    });
}

void YuvomiClient::abortAll()
{
    foreach (QNetworkReply *r, m_replies)
        r->abort();
}

QString YuvomiClient::fileToDataUrl(const QString &localPath) const
{
    QString p = localPath;
    if (p.startsWith(QLatin1String("file://")))
        p = QUrl(p).toLocalFile();
    QFile f(p);
    if (!f.open(QIODevice::ReadOnly))
        return QString();
    const QByteArray bytes = f.readAll();
    const QString mime = QMimeDatabase().mimeTypeForFileNameAndData(p, bytes).name();
    return QStringLiteral("data:") + mime + QStringLiteral(";base64,") + QString::fromLatin1(bytes.toBase64());
}

QString YuvomiClient::newUuid() const
{
    return QUuid::createUuid().toString().mid(1, 36);
}

QVariant YuvomiClient::value(const QString &key, const QVariant &defaultValue) const
{
    return m_settings.value(QStringLiteral("app/") + key, defaultValue);
}

void YuvomiClient::setValue(const QString &key, const QVariant &value)
{
    m_settings.setValue(QStringLiteral("app/") + key, value);
}

QString YuvomiClient::timeZoneId() const
{
    return QString::fromUtf8(QTimeZone::systemTimeZoneId());
}
