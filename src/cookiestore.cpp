#include "cookiestore.h"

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

CookieStore::CookieStore()
{
    QString dir = QStandardPaths::writableLocation(QStandardPaths::AppDataLocation);
    QDir().mkpath(dir);
    m_file = dir + QStringLiteral("/cookies.txt");
    load();
}

void CookieStore::load()
{
    QFile f(m_file);
    if (!f.open(QIODevice::ReadOnly))
        return;
    QList<QNetworkCookie> cookies;
    const QDateTime now = QDateTime::currentDateTimeUtc();
    while (!f.atEnd()) {
        const QByteArray line = f.readLine().trimmed();
        if (line.isEmpty())
            continue;
        foreach (const QNetworkCookie &c, QNetworkCookie::parseCookies(line)) {
            if (c.isSessionCookie() || c.expirationDate() > now)
                cookies.append(c);
        }
    }
    m_jar.setAllCookies(cookies);
}

void CookieStore::save()
{
    QFile f(m_file);
    if (!f.open(QIODevice::WriteOnly | QIODevice::Truncate))
        return;
    f.setPermissions(QFile::ReadOwner | QFile::WriteOwner);
    foreach (const QNetworkCookie &c, m_jar.allCookies()) {
        f.write(c.toRawForm(QNetworkCookie::Full));
        f.write("\n");
    }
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
    QFile::remove(m_file);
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
