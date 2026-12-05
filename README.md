# YuvoFish

YuvoFish is a native Sailfish OS client for [Yuvomi](https://github.com/ulsklyc/yuvomi),
the self-hosted family planner.

> **Unofficial.** YuvoFish is not made, endorsed or supported by the Yuvomi
> project. You need your own Yuvomi server (tested against the API of
> Yuvomi 2.98). Please report problems with this client here, not upstream.

## Features

- **Calendar**: month view, family calendars and subscriptions, recurring
  events (edit or delete one occurrence, this and following, or the whole series),
  attachments.
- **Tasks**: statuses, priorities, assignees, checklists, subtasks, comments, archive.
- **Shopping lists**: categories, quick add ("2 kg flour"), tick off, e-mail a list,
  import the meal plan or pantry, automatic refresh.
- **Meals and recipes**: weekly plan, recipes with photo, scaling servings,
  ingredients to the shopping list, plan a recipe as a meal.
- **Notes, contacts, birthdays, budget, pantry, inventory, waste collection,
  rewards and pocket money, housekeeping, health, shift schedule, documents,
  split expenses, reminders, quick links** and more, through generic list/detail/edit pages.
- **Administration**: users and permissions, invitations, household preferences,
  backups, API tokens, signed-in devices, notification channels, displays.
- **Account**: profile, password, two-factor authentication.
- **API explorer**: every one of the server's ~676 operations can be called from
  the app, so nothing the server offers is out of reach.
- Global search, cover with upcoming events and open tasks, English and Spanish.

Modules switched off in the household's preferences are hidden.

## Signing in

| Mode | Use it for | Notes |
|------|------------|-------|
| Username and password | Full access, including administration | Supports 2FA and recovery codes |
| Pairing code | A phone that should stay signed in | Web app → Settings → Signed-in devices → Add a device. Cannot manage users. |
| API token | Limited access | Only the modules and rights the token was created with |

For a server on your own network with a self-signed certificate, switch on
"Accept self-signed certificate". SSL errors are then ignored **only** for that server.

## Security

- **Credentials are kept in Sailfish Secrets**: the API token, device credential
  and session cookies go to an encrypted collection that only YuvoFish can open
  and that is unlocked by the device lock (Sailjail permission `Secrets`). The
  settings file holds only the server address and the sign-in mode. Versions
  before 0.1.0-2 kept them in plain files; they are moved and deleted on the
  first start. If Secrets cannot be used, nothing is written and you sign in
  again at each start (the profile page says which applies).
- **The app talks only to your server**: requests, images and avatars for any
  other address are blocked, and the token, cookies and CSRF token are attached
  only to requests for the configured scheme, host and port.
- **https is required** over the internet; plain `http://` is accepted only for
  local-network addresses (192.168.x, 10.x, 172.16–31.x, 100.64/10, `.local`,
  `.lan`, `.home.arpa`).
- **Self-signed certificates** are accepted only when you switch it on, only for
  your server, and only the first certificate seen (trust on first use): a
  different certificate later is refused.
- Server text is shown as plain text (no HTML), and only `http(s)://` and
  `mailto:` links from records are opened (in the browser, after you tap them).
- The API explorer copies answers without tokens, passwords or codes, clears
  the clipboard a minute later, and asks before sending a DELETE.
- **Signing out with an API token revokes it** on the server when the token may
  do so (an administrator token); otherwise the app says to revoke it in the
  web app.
- These protections are checked on a device by `tools/nettest` (23 checks).
- Downloads (attachments, database backups) go to `~/Downloads`, where other
  apps can read them; delete backups you no longer need.

Sign out, or revoke the device or token in the web app, if you lose the phone.

## Building

You need the [Sailfish SDK](https://docs.sailfishos.org/Tools/Sailfish_SDK/) (sfdk).

```bash
sfdk config target=SailfishOS-4.6.0.13-aarch64
```

```bash
sfdk build
```

The RPM ends up in `RPMS/`. Install it on a device with `sfdk deploy --sdk` or copy
it over and run `pkcon install-local harbour-yuvofish-*.rpm` (as devel-su).
Build for `armv7hl`, `aarch64` and `i486` to cover all devices.

The app uses only Qt 5.6 / Silica APIs allowed in Jolla Harbour
(`harbour-` prefix, Sailjail permissions in `harbour-yuvofish.desktop`).

## Project layout

```
src/                  C++: HTTP client, cookie store, network factory
qml/services/Api.qml  Session, current user, members, preferences (singleton)
qml/pages/            One page per screen; CollectionPage/ItemPage/FormDialog are the generic engine
qml/js/Modules.js     Configuration of the generic modules (endpoints, fields, actions)
qml/js/Catalog.js     All API operations, for the API explorer (generated)
translations/         Qt Linguist files
tools/                Helper scripts (Python 3, no dependencies)
rpm/                  Spec and changelog
```

## Maintenance scripts

```bash
python3 tools/check.py
```
Static checks of the QML/JS (needs `node`): syntax of every JS block, brackets,
page links, unknown types, shadowed properties.

It also flags JavaScript newer than ES5 and APIs newer than Qt 5.6, which the
phone's QML engine rejects, and components used without `import "../components"`.

`tools/qmlcheck/` is a small Qt program that compiles every QML file of the
installed app with the device's own Qt and Silica. Build it in the SDK target
(`sb2 qmake && sb2 make`), copy it to the phone and run
`/tmp/qmlcheck /usr/share/harbour-yuvofish/qml` as `defaultuser`.

`tools/nettest/` checks on a real device where credentials go, using the app's
own network code: `server.py` runs a test server (https with a self-signed
certificate as "your" server, http on another port as "another host"), and
`nettest` checks that nothing but the own server is reached, that the token,
cookies and CSRF token reach only the own server, that http is refused outside the local network, that a self-signed
certificate is refused unless allowed and then pinned, and that a different
certificate later is refused. Build it in the SDK target like qmlcheck, start
`server.py --cert a` (reachable from the phone as localhost:18443 and
127.0.0.1:18445, for example through `ssh -R`), run
`HOME=/tmp/nettest-home ./nettest phase1`, restart the server with `--cert b`
and run `phase2`.

```bash
python3 tools/i18n.py extract es
```
Lists strings without a Spanish translation; add them to `tools/i18n_es.json`, then:

```bash
python3 tools/i18n.py build es
```
This writes `translations/harbour-yuvofish-es.ts`, the English base file and
`qml/js/TranslatableStrings.js`, so that `lupdate` keeps strings shown through
`qsTranslate` with a variable. A new language is another `i18n_<lang>.json`
plus an entry in `TRANSLATIONS` in `harbour-yuvofish.pro`.

```bash
python3 tools/gen_catalog.py /path/to/yuvomi > qml/js/Catalog.js
```
Regenerates `qml/js/Catalog.js` from a checkout of the Yuvomi server, after the API changes.

```bash
python3 tools/gen_icons.py
```
Redraws the PNG icons.

## Publishing

1. The repository is <https://github.com/Jabato01/harbour-yuvofish>; the spec points there.
2. Update `Version` in the spec and add an entry to `rpm/harbour-yuvofish.changes`.
3. Tag the release (`git tag v0.1.0`), build the RPMs for all architectures and attach
   them to a GitHub release.
4. **Sailfish:Chum**: submit the package to the
   [Chum community repository](https://github.com/sailfishos-chum/main); the spec already
   carries the Chum metadata.
5. **OpenRepos**: create an application at <https://openrepos.net> and upload the RPMs.
6. **Jolla Harbour** (optional): run the Harbour validator (`sfdk check`) first. Harbour
   may reject an app that talks to arbitrary self-hosted servers or uses the
   "ignore SSL errors" option; Chum and OpenRepos have no such rules.

## License

MIT, see [LICENSE](LICENSE). Yuvomi itself is MIT-licensed by its authors;
YuvoFish is an independent project; the Yuvomi name is used only to say which server it works with.

---

## En español

**YuvoFish** es un cliente **no oficial** de Yuvomi para Sailfish OS. Necesitas tu propio servidor Yuvomi.
Permite usar todo lo que ofrece el servidor: calendarios familiares con eventos recurrentes,
tareas, listas de la compra, menús y recetas, notas, contactos, cumpleaños, presupuesto,
despensa, inventario, salud, turnos y más, además de la administración de usuarios,
permisos, copias de seguridad y 2FA. Un explorador de la API da acceso a cualquier
operación que no tenga pantalla propia.

**Compilar:** `sfdk build` con el Sailfish SDK.
**Publicar:** compila para todas las arquitecturas y publica en GitHub Releases, Sailfish:Chum y OpenRepos (pasos de arriba).
**Traducir:** añade las cadenas a `tools/i18n_es.json` y ejecuta `python3 tools/i18n.py build es`.

Las credenciales (token, credencial de dispositivo y cookies de sesión) se guardan
cifradas en Sailfish Secrets, en una colección que solo YuvoFish puede abrir y que se
desbloquea con el bloqueo del teléfono. La app solo se conecta a tu servidor (se bloquean
peticiones e imágenes de cualquier otra dirección), se exige https
fuera de la red local y los certificados autofirmados se fijan la primera vez. Cierra
sesión o revoca el token desde la web si pierdes el teléfono.
