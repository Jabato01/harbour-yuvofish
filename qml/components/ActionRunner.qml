import QtQuick 2.0
import Sailfish.Silica 1.0
import harbour.yuvofish 1.0
import "../js/Util.js" as Util

// Runs a configured action { label, method, path, body, bodyFrom, fields,
// confirm, showResult } against a record. Placeholders like {id} in path
// and bodyFrom take the record's values, {parent} the parent id,
// {server} the server address and {tz} the phone's time zone (IANA name).
QtObject {
    id: runner
    property var remorseHost: null   // an Item to show a remorse timer in

    function params(record, parentId) {
        var p = {}
        if (record) for (var k in record) p[k] = record[k]
        p.parent = parentId
        p.server = client.serverUrl
        p.tz = client.timeZoneId()
        return p
    }

    function fillBody(template, p) {
        var b = {}
        for (var k in template) {
            var v = template[k]
            if (typeof v === "string" && /^\{\w+\}$/.test(v)) b[k] = p[v.substring(1, v.length - 1)]
            else b[k] = v
        }
        return b
    }

    function execute(action, path, body, onDone) {
        Api.call(action.method, path, body, function (d) {
            Api.info(qsTranslate("Modules", action.label) + " ✓")
            if (action.showResult)
                pageStack.push(Qt.resolvedUrl("../pages/DataPage.qml"), { title: qsTranslate("Modules", action.label), content: Util.unwrap(d) })
            if (onDone) onDone(d)
        })
    }

    // --- Create, edit and delete for a collection config ---------------

    function create(cfg, parentId, onDone) {
        var path = Util.fillPath(cfg.create, params(null, parentId))
        var title = qsTr("New: %1").arg(qsTranslate("Modules", cfg.title))
        var dialog
        if (cfg.fields) {
            dialog = pageStack.push(Qt.resolvedUrl("../pages/FormDialog.qml"), { title: title, fields: cfg.fields, values: {}, isNew: true })
        } else {
            dialog = pageStack.push(Qt.resolvedUrl("../pages/JsonEditDialog.qml"), { title: title, value: {}, hint: "POST " + path })
        }
        dialog.accepted.connect(function () {
            Api.post(path, dialog.body, function (d) {
                Api.notifyChanged(cfg.list || cfg.create)
                if (cfg.showCreateResult)
                    pageStack.push(Qt.resolvedUrl("../pages/DataPage.qml"), { title: title, content: Util.unwrap(d) })
                if (onDone) onDone(d)
            })
        })
    }

    function edit(cfg, record, parentId, onDone) {
        var p = params(record, parentId)
        var path = Util.fillPath(cfg.update.path, p)
        var title = Util.guessTitle(record)
        var dialog
        if (cfg.fields) {
            dialog = pageStack.push(Qt.resolvedUrl("../pages/FormDialog.qml"), { title: title, fields: cfg.fields, values: record, isNew: false })
        } else {
            dialog = pageStack.push(Qt.resolvedUrl("../pages/JsonEditDialog.qml"), { title: title, value: record, hint: cfg.update.method + " " + path })
        }
        dialog.accepted.connect(function () {
            Api.call(cfg.update.method, path, updateBody(cfg, record, dialog.body), function (d) {
                Api.notifyChanged(cfg.list || path)
                if (onDone) onDone(d)
            })
        })
    }

    // A PUT replaces the record: fields the form does not show but the
    // route requires (cfg.keepOnUpdate) are sent back as they are.
    function updateBody(cfg, record, body) {
        var b = Util.clone(body) || {}
        var keep = cfg.keepOnUpdate || []
        for (var i = 0; i < keep.length; i++)
            if (b[keep[i]] === undefined && record && record[keep[i]] !== undefined) b[keep[i]] = record[keep[i]]
        return b
    }

    function remove(cfg, record, parentId, host, onDone) {
        var path = Util.fillPath(cfg.remove, params(record, parentId))
        var doIt = function () {
            Api.del(path, null, function () {
                Api.notifyChanged(cfg.list || path)
                if (onDone) onDone()
            })
        }
        if (host && host.remorseDelete) host.remorseDelete(doIt)
        else if (remorseHost) Remorse.popupAction(remorseHost, qsTr("Deleted"), doIt)
        else doIt()
    }

    function run(action, record, parentId, onDone) {
        var p = params(record, parentId)
        var path = Util.fillPath(action.path, p)
        var base = action.bodyFrom ? fillBody(action.bodyFrom, p) : (action.body !== undefined ? action.body : null)
        if (action.fields) {
            var dialog = pageStack.push(Qt.resolvedUrl("../pages/FormDialog.qml"), {
                title: qsTranslate("Modules", action.label), fields: action.fields, values: {}, isNew: true,
                acceptText: qsTr("Run")
            })
            dialog.accepted.connect(function () {
                var b = base ? Util.clone(base) : {}
                for (var k in dialog.body) b[k] = dialog.body[k]
                execute(action, path, b, onDone)
            })
        } else if (action.confirm && remorseHost) {
            Remorse.popupAction(remorseHost, qsTranslate("Modules", action.label), function () {
                execute(action, path, base, onDone)
            })
        } else {
            execute(action, path, base, onDone)
        }
    }
}
