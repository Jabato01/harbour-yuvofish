.pragma library
// Layout of the home screen: the order of the blocks ("today" lists and the
// module grid) and of the modules, and which are hidden. Kept on the phone
// (settings keys home/blocks and home/modules) as JSON: [{id, shown}, ...].

// The blocks of the home screen, in their default order.
var BLOCKS = ["events", "tasks", "meals", "shopping", "birthdays", "modules"]

// A module's id in the layout: its server module key, else what it opens.
function moduleId(m) {
    return m.key || m.collection || m.page
}

function parse(json) {
    if (!json) return []
    try {
        var v = JSON.parse(String(json))
        return Array.isArray(v) ? v : []
    } catch (e) {
        return []
    }
}

// The saved layout merged with the ids that exist now: saved ones in their
// order (unknown ones dropped), new ones appended, shown.
function arrange(ids, json) {
    var saved = parse(json), out = [], seen = {}
    for (var i = 0; i < saved.length; i++) {
        var s = saved[i]
        if (!s || typeof s.id !== "string" || seen[s.id] || ids.indexOf(s.id) < 0) continue
        seen[s.id] = true
        out.push({ id: s.id, shown: s.shown !== false })
    }
    for (var j = 0; j < ids.length; j++)
        if (!seen[ids[j]]) out.push({ id: ids[j], shown: true })
    return out
}

function serialize(list) {
    var out = []
    for (var i = 0; i < list.length; i++) out.push({ id: list[i].id, shown: list[i].shown !== false })
    return JSON.stringify(out)
}

// A copy of the list with entry i moved by delta (-1 up, +1 down).
function moved(list, i, delta) {
    var out = list.slice(0), j = i + delta
    if (j < 0 || j >= out.length) return out
    var t = out[i]
    out[i] = out[j]
    out[j] = t
    return out
}

function moduleIds(modules) {
    var r = []
    for (var i = 0; i < modules.length; i++) r.push(moduleId(modules[i]))
    return r
}
