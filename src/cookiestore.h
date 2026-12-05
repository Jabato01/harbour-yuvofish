#ifndef COOKIESTORE_H
#define COOKIESTORE_H

#include <QNetworkCookieJar>
#include <QNetworkCookie>
#include <QMutex>
#include <QList>
#include <QUrl>

/*
 * One process-wide cookie store, kept in Sailfish Secrets, shared by every
 * QNetworkAccessManager of the app (the client's own one and the ones QML
 * creates for images on other threads). A QNetworkCookieJar is not
 * thread-safe and belongs to one manager, so every manager gets its own
 * SharedCookieJar that forwards to the locked store.
 */
class CookieStore
{
public:
    static CookieStore *instance();

    QList<QNetworkCookie> cookiesForUrl(const QUrl &url);
    bool setCookiesFromUrl(const QList<QNetworkCookie> &cookies, const QUrl &url);
    void clear();

private:
    CookieStore();
    void load();
    void save();
    QByteArray serialize();

    class Jar : public QNetworkCookieJar
    {
    public:
        using QNetworkCookieJar::allCookies;
        using QNetworkCookieJar::setAllCookies;
    };

    QMutex m_mutex;
    Jar m_jar;
    QString m_legacyFile;
};

class SharedCookieJar : public QNetworkCookieJar
{
    Q_OBJECT
public:
    explicit SharedCookieJar(QObject *parent = 0);
    QList<QNetworkCookie> cookiesForUrl(const QUrl &url) const Q_DECL_OVERRIDE;
    bool setCookiesFromUrl(const QList<QNetworkCookie> &cookieList, const QUrl &url) Q_DECL_OVERRIDE;
};

#endif // COOKIESTORE_H
