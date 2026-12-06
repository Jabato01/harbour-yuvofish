# YuvoFish

**English** · [Español](README.es.md)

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
- Home screen you can arrange: show, hide and reorder its sections and modules
  (pencil in its header).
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
- If a certificate that is not your server's comes back (for example from a
  network that blocks or intercepts the connection), the app refuses it and
  says so plainly; try another network or a VPN.
- Server text is shown as plain text (no HTML), and only `http(s)://` and
  `mailto:` links from records are opened (in the browser, after you tap them).
- The API explorer copies answers without tokens, passwords or codes, clears
  the clipboard a minute later, and asks before sending a DELETE.
- **Signing out with an API token revokes it** on the server when the token may
  do so (an administrator token); otherwise the app says to revoke it in the
  web app.
- These protections are checked on a device by `tools/nettest` (24 checks).
- Downloads (attachments, database backups) go to `~/Downloads`, where other
  apps can read them; delete backups you no longer need.

Sign out, or revoke the device or token in the web app, if you lose the phone.

## Installing

Download the RPM for your device from the
[latest release](https://github.com/Jabato01/harbour-yuvofish/releases/latest)
(`aarch64` for most current phones, `armv7hl` for older 32-bit ones, `i486` for
the emulator) and install it with the Sailfish file manager, or:

```bash
pkcon install-local harbour-yuvofish-0.1.0-5.aarch64.rpm
```

Check the download against `SHA256SUMS`. Inclusion in
[Sailfish:Chum](https://github.com/sailfishos-chum/main) has been requested.

## Building

You need the [Sailfish SDK](https://docs.sailfishos.org/Tools/Sailfish_SDK/) (sfdk).

```bash
sfdk config target=SailfishOS-5.1.0.11-aarch64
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
tools/                Helper scripts (Python 3 without dependencies, and node)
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
node tools/apicheck.js openapi.json
```
Builds the body every form and dedicated page would send (from
`qml/js/Modules.js`) and checks it against the server's OpenAPI document:
unknown fields, missing required fields, wrong types and values outside an
enum. Get `openapi.json` from your server's `/api/v1/openapi.json` (it needs a
signed-in session or an API token); `--all` also lists the forms without problems.

**Developer self-test**: with the app closed, add `dev\selftest=true` under
`[app]` in `~/.config/harbour-yuvofish/harbour-yuvofish.conf` and start the
app. Instead of the main page it opens a test page that, for every section,
creates one record named "YuvoFish test …", edits it and deletes it again,
with the same bodies the app's forms send; what the server will not delete
(history) is archived, and leftovers of earlier runs are cleaned up at the
end. Sections that reach other people or outside services are skipped. The
results appear on the page, in the log (`journalctl | grep SELFTEST`) and in
`dev\selftest_failures` in the same file; the setting switches itself off, so
the test runs once. When it is done, pull down and tap "Open the app".
**It writes to the server you are signed in to**: use it
on a test server or when you are fine with that.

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
2. Update `Version` or `Release` in the spec and add an entry to `rpm/harbour-yuvofish.changes`.
3. Tag the release (`git tag v0.1.0-5`), build the RPMs for all architectures and attach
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

