// In-memory stand-in for src/secretstore.cpp: the test never touches the
// device's real Sailfish Secrets collection.
#include "secretstore.h"
#include <QHash>

static QHash<QString, QByteArray> g_secrets;

SecretStore *SecretStore::instance()
{
    static SecretStore store;
    return &store;
}

SecretStore::SecretStore(QObject *parent)
    : QObject(parent), m_manager(0), m_available(true), m_collectionReady(true)
{
}

bool SecretStore::ensureCollection() { return true; }
QByteArray SecretStore::read(const QString &name) { return g_secrets.value(name); }
void SecretStore::remove(const QString &name) { g_secrets.remove(name); }

bool SecretStore::store(const QString &name, const QByteArray &data)
{
    if (data.isEmpty())
        g_secrets.remove(name);
    else
        g_secrets.insert(name, data);
    return true;
}

void SecretStore::storeLater(const QString &name, const QByteArray &data) { store(name, data); }
