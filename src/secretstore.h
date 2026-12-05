#ifndef SECRETSTORE_H
#define SECRETSTORE_H

#include <QByteArray>
#include <QObject>
#include <QString>

namespace Sailfish { namespace Secrets { class SecretManager; } }

/*
 * The app's credentials (API token or device credential, session cookies)
 * live in Sailfish Secrets: an encrypted collection that only this app can
 * open (OwnerOnlyMode) and that is unlocked by the device lock. Nothing
 * secret is written to the app's ordinary files.
 *
 * If the secrets service cannot be used (no Secrets permission, daemon
 * missing), available() is false and nothing is persisted: the sign-in then
 * lasts only until the app closes, which is safer than a plaintext file.
 *
 * Lives in the main thread. Other threads call storeLater(), which is
 * queued to the main thread.
 */
class SecretStore : public QObject
{
    Q_OBJECT
public:
    static SecretStore *instance();

    bool available() const { return m_available; }
    QString lastError() const { return m_lastError; }

    QByteArray read(const QString &name);
    bool store(const QString &name, const QByteArray &data);
    void remove(const QString &name);

public slots:
    /* Thread-safe: runs store() (or remove() for empty data) in the main thread. */
    void storeLater(const QString &name, const QByteArray &data);

private:
    explicit SecretStore(QObject *parent = 0);
    bool ensureCollection();

    Sailfish::Secrets::SecretManager *m_manager;
    bool m_available;
    bool m_collectionReady;
    QString m_lastError;
};

#endif // SECRETSTORE_H
