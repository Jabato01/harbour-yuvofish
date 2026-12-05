#include "networkfactory.h"
#include "cookiestore.h"

#include <QMutexLocker>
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
    if (s->ignoreSslErrors() && s->isServerUrl(reply->url()))
        reply->ignoreSslErrors(errors);
}

QNetworkAccessManager *YuvomiNetworkFactory::create(QObject *parent)
{
    return new YuvomiNetworkManager(parent);
}
