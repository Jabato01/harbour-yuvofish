#include "networkfactory.h"
#include "cookiestore.h"

#include <QCryptographicHash>
#include <QMutexLocker>
#include <QSettings>
#include <QSslCertificate>
#include <QSslConfiguration>
#include <QNetworkReply>
#include <QNetworkRequest>

NetworkSettings *NetworkSettings::instance()
{
    static NetworkSettings s;
    return &s;
}

void NetworkSettings::set(const QUrl &server, const QByteArray &bearer, bool ignoreSslErrors)
{
    QMutexLocker lock(&m_mutex);
    m_server = server;
    m_bearer = bearer;
    m_ignoreSsl = ignoreSslErrors;
}

QUrl NetworkSettings::server()
{
    QMutexLocker lock(&m_mutex);
    return m_server;
}

QByteArray NetworkSettings::bearer()
{
    QMutexLocker lock(&m_mutex);
    return m_bearer;
}

bool NetworkSettings::ignoreSslErrors()
{
    QMutexLocker lock(&m_mutex);
    return m_ignoreSsl;
}

bool NetworkSettings::isServerUrl(const QUrl &url)
{
    QMutexLocker lock(&m_mutex);
    if (!m_server.isValid() || m_server.isEmpty())
        return false;
    return url.scheme() == m_server.scheme()
            && url.host().compare(m_server.host(), Qt::CaseInsensitive) == 0
            && url.port(url.scheme() == QLatin1String("https") ? 443 : 80)
               == m_server.port(m_server.scheme() == QLatin1String("https") ? 443 : 80);
}

YuvomiNetworkManager::YuvomiNetworkManager(QObject *parent)
    : QNetworkAccessManager(parent)
{
    setCookieJar(new SharedCookieJar(this));
    connect(this, SIGNAL(sslErrors(QNetworkReply*,QList<QSslError>)),
            this, SLOT(onSslErrors(QNetworkReply*,QList<QSslError>)));
}

QNetworkReply *YuvomiNetworkManager::createRequest(Operation op, const QNetworkRequest &request,
                                                   QIODevice *outgoingData)
{
    NetworkSettings *s = NetworkSettings::instance();
    const QString scheme = request.url().scheme().toLower();
    // The app talks to one server only. Anything else on the network (an
    // avatar or picture hosted elsewhere, a link in a record) is not fetched:
    // it would tell that host who opened what, and from where. Only local
    // schemes pass besides the own server: ftp:// and any other network
    // scheme Qt may know are blocked as well.
    const bool local = scheme == QLatin1String("file") || scheme == QLatin1String("qrc")
            || scheme == QLatin1String("data") || scheme.isEmpty();
    if (!local && !s->isServerUrl(request.url())) {
        QNetworkRequest blocked(request);
        blocked.setUrl(QUrl(QStringLiteral("blocked:other-host")));
        return QNetworkAccessManager::createRequest(op, blocked, outgoingData);
    }
    if (s->isServerUrl(request.url()) && !request.hasRawHeader("Authorization")) {
        const QByteArray bearer = s->bearer();
        if (!bearer.isEmpty()) {
            QNetworkRequest signedRequest(request);
            signedRequest.setRawHeader("Authorization", "Bearer " + bearer);
            return QNetworkAccessManager::createRequest(op, signedRequest, outgoingData);
        }
    }
    return QNetworkAccessManager::createRequest(op, request, outgoingData);
}

void YuvomiNetworkManager::onSslErrors(QNetworkReply *reply, const QList<QSslError> &errors)
{
    NetworkSettings *s = NetworkSettings::instance();
    // Only for our own server, and only when the user explicitly allowed it.
    if (!s->ignoreSslErrors() || !s->isServerUrl(reply->url()))
        return;
    // Trust on first use: the first certificate seen is pinned, and later
    // only that same certificate is accepted. A different one (a stranger
    // on the network in between) fails like any bad certificate.
    const QSslCertificate cert = reply->sslConfiguration().peerCertificate();
    if (cert.isNull())
        return;
    const QByteArray fingerprint = cert.digest(QCryptographicHash::Sha256).toHex();
    QSettings settings(QStringLiteral("harbour-yuvofish"), QStringLiteral("harbour-yuvofish"));
    const QByteArray pinned = settings.value(QStringLiteral("server/pinnedCertificate")).toByteArray();
    if (pinned.isEmpty()) {
        settings.setValue(QStringLiteral("server/pinnedCertificate"), fingerprint);
        settings.sync();
    } else if (pinned != fingerprint) {
        qWarning("The server certificate differs from the pinned one; refusing the connection");
        return;
    }
    reply->ignoreSslErrors(errors);
}

QNetworkAccessManager *YuvomiNetworkFactory::create(QObject *parent)
{
    return new YuvomiNetworkManager(parent);
}
