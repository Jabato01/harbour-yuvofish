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

**Security note:** the session cookie, device credential or API token are stored
unencrypted in the app's own folders (`~/.local/share/harbour-yuvofish/` for the
cookie, `~/.config/harbour-yuvofish/` for a device credential or token). Sign out (or revoke the device in the web app) if you lose the phone.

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

Las credenciales se guardan sin cifrar en las carpetas propias de la app
(`~/.local/share/harbour-yuvofish/` y `~/.config/harbour-yuvofish/`). Cierra sesión o revoca el dispositivo desde la web si pierdes el teléfono.
