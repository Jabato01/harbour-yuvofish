#include "cookiestore.h"
#include "secretstore.h"

#include <QDateTime>
#include <QDir>
#include <QFile>
#include <QMutexLocker>
#include <QStandardPaths>

CookieStore *CookieStore::instance()
{
    static CookieStore store;
    return &store;
}

static const QString kCookieSecret = QStringLiteral("cookies");

CookieStore::CookieStore()
{
    // Versions before 0.1.0-2 kept the cookies in a plain file: move them
    // into the secret store and delete the file.
    m_legacyFile = QStandardPaths::writableLocation(QStandardPaths::AppDataLocation) + QStringLiteral("/cookies.txt");
    load();
}

static QList<QNetworkCookie> parse(const QByteArray &raw)
{
    QList<QNetworkCookie> cookies;
    const QDateTime now = QDateTime::currentDateTimeUtc();
    foreach (const QByteArray &line, raw.split('\n')) {
        if (line.trimmed().isEmpty())
            continue;
        foreach (const QNetworkCookie &c, QNetworkCookie::parseCookies(line.trimmed())) {
            if (c.isSessionCookie() || c.expirationDate() > now)
                cookies.append(c);
        }
    }
    return cookies;
}

void CookieStore::load()
{
    SecretStore *secrets = SecretStore::instance();
    QFile legacy(m_legacyFile);
    if (legacy.exists()) {
        QByteArray raw;
        if (legacy.open(QIODevice::ReadOnly)) {
            raw = legacy.readAll();
            legacy.close();
        }
        if (secrets->available())
            secrets->store(kCookieSecret, raw);
        legacy.remove();
        m_jar.setAllCookies(parse(raw));
        return;
    }
    m_jar.setAllCookies(parse(secrets->read(kCookieSecret)));
}

QByteArray CookieStore::serialize()
{
    QByteArray out;
    foreach (const QNetworkCookie &c, m_jar.allCookies()) {
        out += c.toRawForm(QNetworkCookie::Full);
        out += '\n';
    }
    return out;
}

void CookieStore::save()
{
    SecretStore::instance()->storeLater(kCookieSecret, serialize());
}

QList<QNetworkCookie> CookieStore::cookiesForUrl(const QUrl &url)
{
    QMutexLocker lock(&m_mutex);
    return m_jar.cookiesForUrl(url);
}

bool CookieStore::setCookiesFromUrl(const QList<QNetworkCookie> &cookies, const QUrl &url)
{
    QMutexLocker lock(&m_mutex);
    const bool changed = m_jar.setCookiesFromUrl(cookies, url);
    if (changed)
        save();
    return changed;
}

void CookieStore::clear()
{
    QMutexLocker lock(&m_mutex);
    m_jar.setAllCookies(QList<QNetworkCookie>());
    QFile::remove(m_legacyFile);
    SecretStore::instance()->storeLater(kCookieSecret, QByteArray());
}

SharedCookieJar::SharedCookieJar(QObject *parent)
    : QNetworkCookieJar(parent)
{
}

QList<QNetworkCookie> SharedCookieJar::cookiesForUrl(const QUrl &url) const
{
    return CookieStore::instance()->cookiesForUrl(url);
}

bool SharedCookieJar::setCookiesFromUrl(const QList<QNetworkCookie> &cookieList, const QUrl &url)
{
    return CookieStore::instance()->setCookiesFromUrl(cookieList, url);
}
