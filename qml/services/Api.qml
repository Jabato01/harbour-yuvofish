pragma Singleton
import QtQuick 2.0
import "../js/Util.js" as Util

// The one place that knows how to talk to Yuvomi. Every page calls
// Api.get/post/put/patch/del and gets (data) on success or (message,
// status, data) on failure. It also keeps the signed-in account, the
// household members and the preferences that many pages need.
QtObject {
    id: api

    property bool signedIn: false
    property var me: null
    property var permissions: null
    property var members: []
    property var preferences: ({})
    property var version: null
    property string lastError: ""
    readonly property bool busy: client.pending > 0
    readonly property bool isAdmin: !!me && me.role === "admin"
    readonly property string currency: preferences && preferences.currency ? preferences.currency : ""
    readonly property var disabledModules: preferences && preferences.disabled_modules ? preferences.disabled_modules : []

    // Emitted after a write so lists elsewhere can refresh themselves.
    signal dataChanged(string area)
    signal sessionLost()
    signal errorOccurred(string message)
    signal infoMessage(string message)

    function info(message) { infoMessage(message) }
    function error(message) { errorOccurred(message) }

    property Connections _clientConnections: Connections {
        target: client
        onUnauthorized: {
            if (api.signedIn) {
                api.signedIn = false
                api.sessionLost()
            }
        }
    }

    function call(method, path, body, onOk, onErr) {
        var payload = (body === undefined || body === null) ? "" : JSON.stringify(body)
        client.request(method, path, payload, function (status, text, error) {
            var data = null
            if (text && text.length) {
                try { data = JSON.parse(text) } catch (e) { data = text }
            }
            if (status >= 200 && status < 300) {
                if (onOk) onOk(data, status)
            } else {
                var msg = error || qsTr("Network error")
                if (data && data.reason === "validation")
                    msg = qsTr("Some fields are missing or not valid.")
                var bad = api.refusedFields(data)
                if (bad) msg += "\n" + qsTr("Check: %1").arg(bad)
                else if (data && data.reason === "validation" && data.details)
                    msg += "\n" + JSON.stringify(data.details)
                api.lastError = msg
                if (onErr) onErr(msg, status, data)
                else api.errorOccurred(msg)
            }
        })
    }

    // The fields a refused request names ({ fields: [{ rule, path }] }, path
    // like "body/expires_at"), as "expires_at, state"; "" when none.
    function refusedFields(data) {
        if (!data || !data.fields || !data.fields.length) return ""
        var names = []
        for (var i = 0; i < data.fields.length; i++) {
            var p = String(data.fields[i].path || "").replace(/^(body|query|params)\/?/, "").replace(/\//g, ".")
            if (p && names.indexOf(p) < 0) names.push(p)
        }
        return names.join(", ")
    }

    function get(path, query, onOk, onErr) { call("GET", path + Util.queryString(query), null, onOk, onErr) }
    function post(path, body, onOk, onErr) { call("POST", path, body === undefined ? {} : body, onOk, onErr) }
    function put(path, body, onOk, onErr) { call("PUT", path, body === undefined ? {} : body, onOk, onErr) }
    function patch(path, body, onOk, onErr) { call("PATCH", path, body === undefined ? {} : body, onOk, onErr) }
    function del(path, body, onOk, onErr) { call("DELETE", path, body, onOk, onErr) }

    // --- Session ------------------------------------------------------

    function loadVersion(onOk, onErr) {
        get("/api/v1/version", null, function (d) { api.version = d; if (onOk) onOk(d) }, onErr)
    }

    // Loads the account and the household context; onOk(true) when signed in.
    function restore(onDone) {
        if (!client.serverUrl) { onDone(false); return }
        get("/api/v1/auth/me", null, function (d) {
            applyMe(d)
            onDone(true)
        }, function (msg, status) {
            onDone(false, status === 0 ? msg : "")
        })
    }

    function applyMe(d) {
        if (!d) return
        if (d.csrfToken) client.setCsrfToken(d.csrfToken)
        api.me = d.user || null
        api.permissions = d.permissions || null
        api.signedIn = !!api.me
        loadPreferences()
        loadMembers()
    }

    function login(username, password, onOk, onTwoFactor, onErr) {
        client.setCredential("session", "")
        post("/api/v1/auth/login", { username: username, password: password }, function (d) {
            if (d && d.twoFactorRequired) { onTwoFactor(d.recoveryAvailable); return }
            applyMe(d)
            onOk()
        }, onErr)
    }

    function verifyTwoFactor(code, onOk, onErr) {
        post("/api/v1/auth/2fa/verify", { code: code }, function (d) {
            applyMe(d)
            if (!d || !d.user) restore(function () { onOk() })
            else onOk()
        }, onErr)
    }

    function deviceId() {
        var id = client.value("deviceId", "")
        if (!id) {
            id = "sailfish-" + client.newUuid()
            client.setValue("deviceId", id)
        }
        return id
    }

    function redeemPairingCode(code, deviceName, onOk, onErr) {
        client.setCredential("session", "")
        post("/api/v1/auth/devices/pair/redeem", {
                 code: code, name: deviceName, platform: "sailfish", device_id: deviceId()
             }, function (d) {
            client.setCredential("device", d.credential)
            restore(function (ok) { if (ok) onOk(); else onErr(qsTr("The device could not sign in")) })
        }, onErr)
    }

    function useApiToken(token, onOk, onErr) {
        client.setCredential("token", token)
        restore(function (ok, msg) {
            if (ok) onOk()
            else { client.setCredential("session", ""); onErr(msg || qsTr("The token was refused")) }
        })
    }

    function logout(onDone) {
        var finish = function () {
            client.clearCredentials()
            api.signedIn = false
            api.me = null
            api.permissions = null
            api.members = []
            if (onDone) onDone()
        }
        if (client.authMode === "device")
            del("/api/v1/auth/devices/current", null, finish, finish)
        else if (client.authMode === "token")
            revokeOwnToken(finish)
        else
            post("/api/v1/auth/logout", {}, finish, finish)
    }

    // An API token stays valid on the server after it is forgotten here, so
    // signing out revokes it. The server finds a token by its first 12
    // characters; revoking needs an administrator token, so when that is not
    // possible the user is told to revoke it in the web app.
    function revokeOwnToken(onDone) {
        var prefix = client.bearerPrefix()
        var notRevoked = function () {
            api.error(qsTr("Signed out here, but the token could not be revoked: revoke it in the Yuvomi web app (Settings → API tokens)."))
            onDone()
        }
        get("/api/v1/auth/api-tokens", null, function (d) {
            var tokens = Util.listOf(d)
            for (var i = 0; i < tokens.length; i++) {
                if (tokens[i].token_prefix === prefix && !tokens[i].revoked_at) {
                    del("/api/v1/auth/api-tokens/" + tokens[i].id, null, function () {
                        api.info(qsTr("Signed out and the token revoked"))
                        onDone()
                    }, notRevoked)
                    return
                }
            }
            notRevoked()
        }, notRevoked)
    }

    // --- Shared household data ----------------------------------------

    function loadMembers(onOk) {
        get("/api/v1/family/members", null, function (d) {
            api.members = Util.listOf(d)
            if (onOk) onOk(api.members)
        }, function () {
            // A restricted account may not read the list; fall back to users.
            get("/api/v1/auth/users", null, function (u) {
                api.members = Util.listOf(u)
                if (onOk) onOk(api.members)
            }, function () {})
        })
    }

    function loadPreferences(onOk) {
        get("/api/v1/preferences", null, function (d) {
            api.preferences = Util.unwrap(d) || {}
            if (onOk) onOk(api.preferences)
        }, function () {})
    }

    // Yuvomi stores its seed shopping categories and pantry locations under
    // German names and translates them only for display; a name the household
    // changed stays as it is. Same mapping as the web app's
    // utils/shopping-categories.js and utils/pantry-locations.js.
    readonly property var seedNames: ({
        "Obst & Gemüse": QT_TRANSLATE_NOOP("Seeds", "Fruit & vegetables"),
        "Backwaren": QT_TRANSLATE_NOOP("Seeds", "Bakery"),
        "Milchprodukte": QT_TRANSLATE_NOOP("Seeds", "Dairy"),
        "Fleisch & Fisch": QT_TRANSLATE_NOOP("Seeds", "Meat & fish"),
        "Tiefkühl": QT_TRANSLATE_NOOP("Seeds", "Frozen"),
        "Getränke": QT_TRANSLATE_NOOP("Seeds", "Drinks"),
        "Haushalt": QT_TRANSLATE_NOOP("Seeds", "Household"),
        "Drogerie": QT_TRANSLATE_NOOP("Seeds", "Drugstore"),
        "Sonstiges": QT_TRANSLATE_NOOP("Seeds", "Other"),
        "Vorratsschrank": QT_TRANSLATE_NOOP("Seeds", "Pantry cupboard"),
        "Kühlschrank": QT_TRANSLATE_NOOP("Seeds", "Fridge"),
        "Gefrierschrank": QT_TRANSLATE_NOOP("Seeds", "Freezer"),
        "Keller": QT_TRANSLATE_NOOP("Seeds", "Cellar")
    })
    function seedLabel(name) {
        var en = seedNames[name]
        return en ? qsTranslate("Seeds", en) : name
    }

    // The picture of a recipe: its own upload, else the thumbnail of the recipe
    // provider (Mealie, Tandoor, ...) it mirrors, else none.
    function recipeImageUrl(r, bust) {
        if (!r || !r.id) return ""
        if (Util.truthy(r.has_own_image))
            return client.absoluteUrl("/api/v1/recipes/" + r.id + "/image?v=" + (r.image_version || r.updated_at || "") + (bust ? "&b=" + bust : ""))
        if (Util.truthy(r.provider_has_image))
            return client.absoluteUrl("/api/v1/recipes/" + r.id + "/provider-thumbnail")
        return ""
    }

    function memberName(id) {
        for (var i = 0; i < members.length; i++)
            if (members[i].id === id) return members[i].display_name || members[i].username
        return ""
    }

    function memberColor(id) {
        for (var i = 0; i < members.length; i++)
            if (members[i].id === id) return members[i].avatar_color || "#888888"
        return "#888888"
    }

    function moduleEnabled(key) {
        return disabledModules.indexOf(key) < 0
    }

    function notifyChanged(area) { dataChanged(area) }
}
