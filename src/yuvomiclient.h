#ifndef YUVOMICLIENT_H
#define YUVOMICLIENT_H

#include <QObject>
#include <QJSValue>
#include <QSettings>
#include <QUrl>
#include <QVariant>

class QNetworkReply;
class YuvomiNetworkManager;

/*
 * The HTTP side of the app. QML talks to the Yuvomi REST API only through
 * request(): it adds the server address, the session CSRF token or the
 * bearer credential, refreshes a stale CSRF token once, and answers the
 * callback with (status, bodyText, errorText). Status 0 is a network error.
 */
class YuvomiClient : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QString serverUrl READ serverUrl NOTIFY configChanged)
    Q_PROPERTY(QString authMode READ authMode NOTIFY configChanged)
    Q_PROPERTY(bool ignoreSslErrors READ ignoreSslErrors NOTIFY configChanged)
    Q_PROPERTY(bool hasBearer READ hasBearer NOTIFY configChanged)
    Q_PROPERTY(int pending READ pending NOTIFY pendingChanged)
    Q_PROPERTY(QString appVersion READ appVersion CONSTANT)
    /* False when Sailfish Secrets cannot be used: the sign-in is then kept in memory only. */
    Q_PROPERTY(bool secureStorage READ secureStorage CONSTANT)

public:
    explicit YuvomiClient(QObject *parent = 0);

    QString serverUrl() const { return m_server; }
    QString authMode() const { return m_authMode; }
    bool ignoreSslErrors() const { return m_ignoreSsl; }
    bool hasBearer() const { return !m_bearer.isEmpty(); }
    int pending() const { return m_pending; }
    QString appVersion() const;
    bool secureStorage() const;

    /* Why this server address is refused, or an empty string. Plain http is
       allowed only for addresses on the local network. */
    Q_INVOKABLE QString urlProblem(const QString &serverUrl) const;

    /* Sets the server and the TLS policy; clears credentials if the server changes. */
    Q_INVOKABLE void configure(const QString &serverUrl, bool ignoreSslErrors);
    /* mode: "session" (cookie + CSRF), "device" or "token" (bearer). */
    Q_INVOKABLE void setCredential(const QString &mode, const QString &bearer);
    Q_INVOKABLE void setCsrfToken(const QString &token);
    /* Forgets cookies, CSRF token and bearer. */
    Q_INVOKABLE void clearCredentials();
    /* The first 12 characters of the bearer: how the server lists a token. Not secret. */
    Q_INVOKABLE QString bearerPrefix() const { return QString::fromUtf8(m_bearer.left(12)); }

    Q_INVOKABLE int request(const QString &method, const QString &path,
                            const QString &jsonBody, const QJSValue &callback);
    /* Saves a response body to ~/Downloads; callback(ok, filePathOrError). */
    Q_INVOKABLE void download(const QString &path, const QString &fileName, const QJSValue &callback);
    Q_INVOKABLE void abortAll();

    Q_INVOKABLE QString absoluteUrl(const QString &path) const;
    Q_INVOKABLE QString fileToDataUrl(const QString &localPath) const;
    Q_INVOKABLE QString newUuid() const;
    /* The phone's time zone as an IANA name, e.g. "Europe/Madrid". */
    Q_INVOKABLE QString timeZoneId() const;

    /* Small persistent app preferences for QML. */
    Q_INVOKABLE QVariant value(const QString &key, const QVariant &defaultValue = QVariant()) const;
    Q_INVOKABLE void setValue(const QString &key, const QVariant &value);

signals:
    void configChanged();
    void pendingChanged();
    /* A request came back 401 in a way that means the sign-in is gone. */
    void unauthorized();

private:
    struct Call {
        QString method;
        QString path;
        QByteArray body;
        QJSValue callback;
        bool retried;
        QByteArray idempotencyKey;
    };

    void send(const Call &call);
    void finish(QNetworkReply *reply, const Call &call);
    void applyNetworkSettings();
    QNetworkReply *startRequest(const Call &call);
    static bool isStateChanging(const QString &method);

    YuvomiNetworkManager *m_nam;
    QSettings m_settings;
    QString m_server;
    QString m_authMode;
    QByteArray m_bearer;
    QByteArray m_csrf;
    bool m_ignoreSsl;
    int m_pending;
    QList<QNetworkReply *> m_replies;
};

#endif // YUVOMICLIENT_H
