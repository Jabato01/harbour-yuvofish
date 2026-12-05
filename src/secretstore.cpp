#include "secretstore.h"

#include <QCoreApplication>
#include <QMetaObject>
#include <QThread>

#include <Secrets/createcollectionrequest.h>
#include <Secrets/deletesecretrequest.h>
#include <Secrets/result.h>
#include <Secrets/secret.h>
#include <Secrets/secretmanager.h>
#include <Secrets/storedsecretrequest.h>
#include <Secrets/storesecretrequest.h>

using namespace Sailfish::Secrets;

static const QString kCollection = QStringLiteral("harbouryuvofish");

static Secret::Identifier identifierFor(const QString &name)
{
    return Secret::Identifier(name, kCollection, SecretManager::DefaultEncryptedStoragePluginName);
}

SecretStore *SecretStore::instance()
{
    static SecretStore *store = 0;
    if (!store) {
        store = new SecretStore;
        if (QCoreApplication::instance())
            store->moveToThread(QCoreApplication::instance()->thread());
    }
    return store;
}

SecretStore::SecretStore(QObject *parent)
    : QObject(parent)
    , m_manager(new SecretManager(this))
    , m_available(false)
    , m_collectionReady(false)
{
    m_available = ensureCollection();
}

bool SecretStore::ensureCollection()
{
    if (m_collectionReady)
        return true;
    CreateCollectionRequest req;
    req.setManager(m_manager);
    req.setCollectionName(kCollection);
    req.setCollectionLockType(CreateCollectionRequest::DeviceLock);
    req.setDeviceLockUnlockSemantic(SecretManager::DeviceLockKeepUnlocked);
    req.setAccessControlMode(SecretManager::OwnerOnlyMode);
    req.setUserInteractionMode(SecretManager::PreventInteraction);
    req.setStoragePluginName(SecretManager::DefaultEncryptedStoragePluginName);
    req.setEncryptionPluginName(SecretManager::DefaultEncryptedStoragePluginName);
    req.setAuthenticationPluginName(SecretManager::DefaultAuthenticationPluginName);
    req.startRequest();
    req.waitForFinished();
    const Result r = req.result();
    if (r.code() == Result::Succeeded || r.errorCode() == Result::CollectionAlreadyExistsError) {
        m_collectionReady = true;
        m_lastError.clear();
        return true;
    }
    m_lastError = r.errorMessage();
    qWarning("Secrets unavailable (%d): %s", int(r.errorCode()), qPrintable(r.errorMessage()));
    return false;
}

QByteArray SecretStore::read(const QString &name)
{
    if (!m_available)
        return QByteArray();
    StoredSecretRequest req;
    req.setManager(m_manager);
    req.setIdentifier(identifierFor(name));
    req.setUserInteractionMode(SecretManager::PreventInteraction);
    req.startRequest();
    req.waitForFinished();
    if (req.result().code() != Result::Succeeded)
        return QByteArray();
    return req.secret().data();
}

void SecretStore::remove(const QString &name)
{
    if (!m_available)
        return;
    DeleteSecretRequest req;
    req.setManager(m_manager);
    req.setIdentifier(identifierFor(name));
    req.setUserInteractionMode(SecretManager::PreventInteraction);
    req.startRequest();
    req.waitForFinished();
}

bool SecretStore::store(const QString &name, const QByteArray &data)
{
    if (!m_available)
        return false;
    // A stored secret cannot be overwritten in place.
    remove(name);
    if (data.isEmpty())
        return true;
    Secret secret(identifierFor(name));
    secret.setType(Secret::TypeBlob);
    secret.setData(data);
    StoreSecretRequest req;
    req.setManager(m_manager);
    req.setSecretStorageType(StoreSecretRequest::CollectionSecret);
    req.setUserInteractionMode(SecretManager::PreventInteraction);
    req.setSecret(secret);
    req.startRequest();
    req.waitForFinished();
    if (req.result().code() != Result::Succeeded) {
        m_lastError = req.result().errorMessage();
        qWarning("Could not store secret %s: %s", qPrintable(name), qPrintable(m_lastError));
        return false;
    }
    return true;
}

void SecretStore::storeLater(const QString &name, const QByteArray &data)
{
    if (QThread::currentThread() != thread()) {
        QMetaObject::invokeMethod(this, "storeLater", Qt::QueuedConnection,
                                  Q_ARG(QString, name), Q_ARG(QByteArray, data));
        return;
    }
    store(name, data);
}
