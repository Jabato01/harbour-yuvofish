import QtQuick 2.0
import Sailfish.Silica 1.0
import harbour.yuvofish 1.0
import "../js/Util.js" as Util
import "../js/Modules.js" as Modules

// Developer self-test, opened once when the settings file has dev/selftest=true:
// for each section it creates one record named "YuvoFish test ...", edits it
// where the app can, and deletes it again, with the bodies the app's own
// forms send. Results go to the page and to the log ("SELFTEST" lines).
// Sections whose records cannot be deleted from the app, or that reach
// other people or other servers (users, invitations, guests, notification
// channels, external sources), are left out.
Page {
    id: page
    property int passed: 0
    property int failed: 0
    property int skipped: 0
    property bool running: true
    property var steps: []
    property int index: 0
    readonly property string mark: "YuvoFish test"

    // Not run: they reach other people or servers, or leave records the
    // app cannot delete.
    readonly property var skip: ({
        invites: "sends an invitation", apiTokens: "tokens are tested at sign-out",
        notificationChannels: "contacts an outside service", calendarSubscriptions: "fetches an outside calendar",
        wasteSources: "fetches an outside source", pocketMoney: "opens an account for a member",
        splitGroupMembers: "changes group membership", budgetTransfers: "cannot be deleted from the app",
        maintenanceLog: "cannot be deleted from the app", splitSettlements: "cannot be deleted from the app",
        budgetPlans: "edits an existing category", rewardParticipants: "edits existing members",
        extensionModules: "edits installed modules", housekeepingVisits: "no create", reminders: "no create",
        devices: "no create"
    })
    // Sub-sections tested inside their parent's test record.
    readonly property var childOf: ({
        inventoryServiceLog: "inventory", budgetSubcategories: "budgetCategories",
        medicationSchedules: "medications", medicationLogs: "medications",
        splitGroupExpenses: "splitExpenses", splitRecurring: "splitExpenses"
    })

    ListModel { id: lines }

    function log(kind, text) {
        console.log("SELFTEST " + kind + " " + text)
        lines.append({ kind: kind, text: text })
        if (kind === "PASS") passed++
        else if (kind === "FAIL") failed++
        else if (kind === "SKIP") skipped++
        view.positionViewAtEnd()
    }

    // --- values as the form editors produce them -----------------------
    function sample(f, label, options) {
        if (f.example !== undefined) return f.example
        if (f.defaultToday) return Util.isoDate(new Date())
        if (f.defaultNow) return Util.isoDateTime(new Date())
        if (f.defaultHoursAhead) { var l = Util.isoDateTime(Util.hoursAhead(f.defaultHoursAhead)); return f.utc ? Util.utcStamp(l) : l }
        var soon = Util.addDays(new Date(), 3)
        switch (f.type) {
        case "number": case "money": return 2
        case "integer": return 2
        case "cents": return 150
        case "decimal": return "2.50"
        case "date": return Util.isoDate(soon)
        case "time": return "10:30"
        case "datetime": return f.utc ? Util.utcStamp(Util.isoDateTime(soon)) : Util.isoDateTime(soon)
        case "bool": return false
        case "flag": return 0
        case "color": return "#3366cc"
        case "enum": return f.options && f.options.length ? f.options[0].value : ""
        case "member": return Api.me.id
        case "members": return [Api.me.id]
        case "remoteEnum": return options && options.length ? options[0] : undefined
        case "url": return "https://example.org/"
        case "email": return "yuvofish-test@example.org"
        case "phone": return "+34600000000"
        case "password": return "YuvoFish-test-123"
        case "json": return {}
        case "file": return "data:text/plain;base64," + Qt.btoa("YuvoFish test")
        case "multiline": return page.mark
        default:
            return /^(name|title|label|display_name|lab_name|description)$/.test(f.key) ? page.mark + " " + label : "test"
        }
    }

    // Loads the options of every remoteEnum field, then calls back.
    function loadOptions(fields, parentId, done) {
        var opts = {}
        var pending = []
        for (var i = 0; i < (fields || []).length; i++)
            if (fields[i].type === "remoteEnum") pending.push(fields[i])
        var next = function () {
            if (!pending.length) { done(opts); return }
            var f = pending.shift()
            Api.get(Util.fillPath(f.source, { parent: parentId }), null, function (d) {
                var rows = Util.listOf(d), vals = []
                for (var j = 0; j < rows.length; j++) if (rows[j][f.valueField || "id"] !== undefined) vals.push(rows[j][f.valueField || "id"])
                opts[f.key] = vals
                next()
            }, function () { opts[f.key] = []; next() })
        }
        next()
    }

    function buildBody(cfg, label, opts, isNew) {
        var b = cfg.createBody ? Util.clone(cfg.createBody) : {}
        var fields = cfg.fields || []
        for (var i = 0; i < fields.length; i++) {
            var f = fields[i]
            if (f.createOnly && !isNew) continue
            var v = sample(f, label, opts[f.key])
            if (v === undefined) {
                if (f.required) return { missing: f.key }
                continue
            }
            if (f.type === "file" && f.nameKey) b[f.nameKey] = "yuvofish-test.txt"
            if (f.type === "cents") v = Math.round(Number(v) * 100)
            b[f.key] = v
        }
        return b
    }

    // The created record's id: from the answer, else found by its name.
    function idFrom(cfg, answer, body) {
        var r = Util.unwrap(answer)
        if (r && r.item) r = r.item
        var key = cfg.idField || "id"
        if (r && r[key] !== undefined && r[key] !== null) return r[key]
        if (r && r.id !== undefined) return r.id
        return null
    }

    function findByName(cfg, parentId, body, done) {
        if (!cfg.list) { done(null); return }
        Api.get(Util.fillPath(cfg.list, { parent: parentId }), null, function (d) {
            var rows = Util.listOf(d, cfg.listKey)
            var key = cfg.idField || "id"
            for (var i = 0; i < rows.length; i++)
                for (var k in body)
                    if (typeof body[k] === "string" && body[k].indexOf(page.mark) === 0 && rows[i][k] === body[k]) { done(rows[i][key]); return }
            done(null)
        }, function () { done(null) })
    }

    // create → (update) → (children) → delete, then next().
    function testCollection(name, parentId, label, next, withChildren) {
        var cfg = Modules.collections[name]
        loadOptions(cfg.fields, parentId, function (opts) {
            var body = buildBody(cfg, label, opts, true)
            if (body.missing) { log("SKIP", label + ": no " + body.missing + " to choose from"); next(); return }
            var p = { parent: parentId }
            Api.post(Util.fillPath(cfg.create, p), body, function (d) {
                var id = idFrom(cfg, d, body)
                var afterId = function (id) {
                    if (id === null || id === undefined) { log("FAIL", label + ": created, but no id came back (check for a leftover)"); next(); return }
                    log("PASS", label + ": create")
                    var p2 = { parent: parentId, id: id }
                    p2[cfg.idField || "id"] = id
                    var remove = function () {
                        if (!cfg.remove) { log("FAIL", label + ": created, but cannot be deleted"); next(); return }
                        Api.del(Util.fillPath(cfg.remove, p2), null, function () { log("PASS", label + ": delete"); next() },
                                function (msg, status) { log("FAIL", label + ": delete → " + status + " " + msg); next() })
                    }
                    var children = function () {
                        var kids = []
                        if (withChildren) for (var c in page.childOf) if (page.childOf[c] === name) kids.push(c)
                        var runKid = function () {
                            if (!kids.length) { remove(); return }
                            var k = kids.shift()
                            testCollection(k, id, label + " › " + qsTranslate("Modules", Modules.collections[k].title), runKid, false)
                        }
                        runKid()
                    }
                    if (cfg.update && cfg.fields) {
                        var ub = buildBody(cfg, label + " (edited)", opts, false)
                        Api.call(cfg.update.method || "PUT", Util.fillPath(cfg.update.path, p2), ub, function () {
                            log("PASS", label + ": edit"); children()
                        }, function (msg, status) { log("FAIL", label + ": edit → " + status + " " + msg); children() })
                    } else children()
                }
                if (id === null) findByName(cfg, parentId, body, afterId)
                else afterId(id)
            }, function (msg, status) {
                log("FAIL", label + ": create → " + status + " " + msg.replace(/\n/g, " ") + " | " + JSON.stringify(body).substring(0, 300))
                next()
            })
        })
    }

    // --- the pages with their own dialogs --------------------------------
    // Each runs create → delete with the body its dialog builds.
    function pageSteps() {
        var day = Util.isoDate(Util.addDays(new Date(), 3))
        var one = function (label, create, body, delPath, idKey) {
            return function (next) {
                Api.post(create, body, function (d) {
                    var r = Util.unwrap(d)
                    var id = r ? (r[idKey || "id"] !== undefined ? r[idKey || "id"] : (r.item ? r.item.id : null)) : null
                    if (id === null || id === undefined) { log("FAIL", label + ": created, but no id came back (check for a leftover)"); next(); return }
                    log("PASS", label + ": create")
                    Api.del(delPath.replace("{id}", id), null, function () { log("PASS", label + ": delete"); next() },
                            function (msg, status) { log("FAIL", label + ": delete → " + status + " " + msg); next() })
                }, function (msg, status) { log("FAIL", label + ": create → " + status + " " + msg.replace(/\n/g, " ")); next() })
            }
        }
        var s = []
        s.push(one("Calendar event", "/api/v1/calendar", {
            title: mark + " event", all_day: false, start_datetime: day + "T10:00", end_datetime: day + "T11:00",
            location: null, description: null, visibility: "private", assigned_to: null, countdown: false, color: null
        }, "/api/v1/calendar/{id}"))
        s.push(one("All-day event", "/api/v1/calendar", {
            title: mark + " all-day", all_day: true, start_datetime: day, end_datetime: null,
            location: null, description: null, visibility: "private", assigned_to: null, countdown: false, color: null
        }, "/api/v1/calendar/{id}"))
        // A task with a subtask and a comment.
        s.push(function (next) {
            Api.post("/api/v1/tasks", { title: mark + " task", description: null, priority: "none", start_date: null, due_date: day,
                         due_time: null, assigned_to: null, tags: [], points: 0, visibility: "private", is_recurring: false,
                         recurrence_rule: null, recurrence_from_completion: false }, function (d) {
                var t = Util.unwrap(d)
                if (!t || !t.id) { log("FAIL", "Task" + ": no id"); next(); return }
                log("PASS", "Task" + ": create")
                var finish = function () {
                    Api.del("/api/v1/tasks/" + t.id, null, function () { log("PASS", "Task" + ": delete"); next() },
                            function (msg, status) { log("FAIL", "Task" + ": delete → " + status + " " + msg); next() })
                }
                Api.put("/api/v1/tasks/" + t.id, { title: mark + " task (edited)", description: "x", priority: "high", due_date: day,
                            due_time: "10:00", assigned_to: [Api.me.id], tags: ["test"], points: 1, visibility: "private",
                            is_recurring: true, recurrence_rule: "FREQ=WEEKLY;INTERVAL=1", recurrence_from_completion: false }, function () {
                    log("PASS", "Task" + ": edit")
                    Api.patch("/api/v1/tasks/" + t.id + "/status", { status: "done" }, function () {
                        log("PASS", "Task" + ": done")
                        Api.post("/api/v1/tasks/" + t.id + "/comments", { comment: mark }, function (c) {
                            log("PASS", "Task" + ": comment")
                            var cm = Util.unwrap(c)
                            if (cm && cm.id) Api.del("/api/v1/tasks/" + t.id + "/comments/" + cm.id, null, function () { log("PASS", "Task" + ": delete comment"); finish() },
                                                     function (msg, status) { log("FAIL", "Task" + ": delete comment → " + status + " " + msg); finish() })
                            else finish()
                        }, function (msg, status) { log("FAIL", "Task" + ": comment → " + status + " " + msg); finish() })
                    }, function (msg, status) { log("FAIL", "Task" + ": done → " + status + " " + msg); finish() })
                }, function (msg, status) { log("FAIL", "Task" + ": edit → " + status + " " + msg.replace(/\n/g, " ")); finish() })
            }, function (msg, status) { log("FAIL", "Task" + ": create → " + status + " " + msg.replace(/\n/g, " ")); next() })
        })
        // A shopping list with one item, checked off.
        s.push(function (next) {
            Api.post("/api/v1/shopping", { name: mark + " list" }, function (d) {
                var l = Util.unwrap(d)
                if (!l || !l.id) { log("FAIL", "Shopping list" + ": no id"); next(); return }
                log("PASS", "Shopping list" + ": create")
                var finish = function () {
                    Api.del("/api/v1/shopping/" + l.id, null, function () { log("PASS", "Shopping list" + ": delete"); next() },
                            function (msg, status) { log("FAIL", "Shopping list" + ": delete → " + status + " " + msg); next() })
                }
                Api.post("/api/v1/shopping/" + l.id + "/items", { name: mark + " flour", quantity: "2 kg" }, function (r) {
                    var it = Util.unwrap(r)
                    if (it && it.item) it = it.item
                    log("PASS", "Shopping item" + ": create")
                    if (!it || !it.id) { finish(); return }
                    Api.patch("/api/v1/shopping/items/" + it.id, { is_checked: 1 }, function () {
                        log("PASS", "Shopping item" + ": check")
                        Api.del("/api/v1/shopping/items/" + it.id, null, function () { log("PASS", "Shopping item" + ": delete"); finish() },
                                function (msg, status) { log("FAIL", "Shopping item" + ": delete → " + status + " " + msg); finish() })
                    }, function (msg, status) { log("FAIL", "Shopping item" + ": check → " + status + " " + msg); finish() })
                }, function (msg, status) { log("FAIL", "Shopping item" + ": create → " + status + " " + msg.replace(/\n/g, " ")); finish() })
            }, function (msg, status) { log("FAIL", "Shopping list" + ": create → " + status + " " + msg); next() })
        })
        s.push(one("Meal", "/api/v1/meals", { date: day, meal_type: "dinner", title: mark + " meal", notes: null,
                                                     recipe_url: null, recipe_id: null, cook_user_id: null }, "/api/v1/meals/{id}"))
        s.push(one("Note", "/api/v1/notes", { title: mark + " note", content: mark, color: null, category_ids: [],
                                                     visibility: "private", pinned: 0 }, "/api/v1/notes/{id}"))
        s.push(one("Recipe", "/api/v1/recipes", { title: mark + " recipe", notes: null, recipe_url: null, meal_types: ["dinner"],
                                                         servings: 2, ingredients: [{ name: "Water", quantity: "1 l", category: null }] }, "/api/v1/recipes/{id}"))
        // Own availability: set, then clear.
        s.push(function (next) {
            var f = null, av = Modules.collections.availability.listActions[0].fields
            for (var i = 0; i < av.length; i++) if (av[i].key === "expires_at") f = av[i]
            var b = { state: "busy", note: mark, expires_at: page.sample(f, "", null) }
            Api.put("/api/v1/availability", b, function () {
                log("PASS", "Availability" + ": set")
                Api.del("/api/v1/availability", null, function () { log("PASS", "Availability" + ": clear"); next() },
                        function (msg, status) { log("FAIL", "Availability" + ": clear → " + status + " " + msg); next() })
            }, function (msg, status) { log("FAIL", "Availability" + ": set → " + status + " " + msg.replace(/\n/g, " ") + " | " + JSON.stringify(b)); next() })
        })
        return s
    }

    function plan() {
        var s = pageSteps()
        var names = Object.keys(Modules.collections)
        for (var i = 0; i < names.length; i++) {
            (function (name) {
                var cfg = Modules.collections[name]
                var label = qsTranslate("Modules", cfg.title)
                if (page.childOf[name]) return
                if (page.skip[name]) { s.push(function (next) { log("SKIP", label + ": " + page.skip[name]); next() }); return }
                if (!cfg.create || !cfg.fields) return
                if (cfg.create.indexOf("{parent}") >= 0) return
                s.push(function (next) { page.testCollection(name, null, label, next, true) })
            })(names[i])
        }
        return s
    }

    function run() {
        if (index >= steps.length) {
            running = false
            log("DONE", passed + " passed, " + failed + " failed, " + skipped + " skipped")
            return
        }
        var step = steps[index++]
        step(function () { runTimer.start() })
    }
    // One step after another, letting the event loop breathe in between.
    Timer { id: runTimer; interval: 50; onTriggered: page.run() }

    Component.onCompleted: {
        log("INFO", "server " + client.serverUrl + ", " + (Api.me ? Api.me.username : "?"))
        steps = plan()
        run()
    }

    SilicaListView {
        id: view
        anchors.fill: parent
        header: PageHeader {
            title: "Self-test"
            description: page.running ? "…" : page.passed + " ✓  " + page.failed + " ✗  " + page.skipped + " –"
        }
        model: lines
        delegate: Label {
            x: Theme.horizontalPageMargin
            width: view.width - 2 * Theme.horizontalPageMargin
            wrapMode: Text.Wrap
            font.pixelSize: Theme.fontSizeExtraSmall
            color: model.kind === "FAIL" ? "#ff6060" : model.kind === "PASS" ? Theme.highlightColor : Theme.secondaryColor
            text: (model.kind === "PASS" ? "✓ " : model.kind === "FAIL" ? "✗ " : "– ") + model.text
        }
        VerticalScrollDecorator { }
    }
}
