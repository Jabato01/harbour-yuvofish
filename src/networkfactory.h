#ifndef NETWORKFACTORY_H
#define NETWORKFACTORY_H

#include <QNetworkAccessManager>
#include <QQmlNetworkAccessManagerFactory>
#include <QMutex>
#include <QSslError>
#include <QUrl>

/*
 * Settings every network manager of the app reads: which server we talk to,
 * the bearer credential (device or API token mode) and whether TLS errors
 * may be ignored for a self-signed home server.
 */
class NetworkSettings
{
public:
    static NetworkSettings *instance();

    void set(const QUrl &server, const QByteArray &bearer, bool ignoreSslErrors);
    QUrl server();
    QByteArray bearer();
    bool ignoreSslErrors();
    bool isServerUrl(const QUrl &url);

private:
    QMutex m_mutex;
    QUrl m_server;
    QByteArray m_bearer;
    bool m_ignoreSsl = false;
};

/* A manager with the shared cookie jar that signs requests to our server. */
class YuvomiNetworkManager : public QNetworkAccessManager
{
    Q_OBJECT
public:
    explicit YuvomiNetworkManager(QObject *parent = 0);

protected:
    QNetworkReply *createRequest(Operation op, const QNetworkRequest &request,
                                 QIODevice *outgoingData) Q_DECL_OVERRIDE;

private slots:
    void onSslErrors(QNetworkReply *reply, const QList<QSslError> &errors);
};

class YuvomiNetworkFactory : public QQmlNetworkAccessManagerFactory
{
public:
    QNetworkAccessManager *create(QObject *parent) Q_DECL_OVERRIDE;
};

#endif // NETWORKFACTORY_H
