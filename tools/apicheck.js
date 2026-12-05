#!/usr/bin/env node
// Checks the forms of js/Modules.js against the server's OpenAPI document:
// for every create, update and action with fields it builds the body the app
// would send (one sample value per field type, as FieldEditor produces it)
// and validates it against the request schema of that route.
//
//   node tools/apicheck.js openapi.json            all problems
//   node tools/apicheck.js openapi.json --all      also the routes that pass
//
// The OpenAPI document needs a sign-in on the server; it can also be built
// on the server with server/openapi.js (buildOpenApiSpec).
"use strict"
const fs = require("fs")
const path = require("path")

const specFile = process.argv[2]
const showAll = process.argv.indexOf("--all") >= 0
if (!specFile) { console.error("usage: apicheck.js openapi.json [--all]"); process.exit(2) }
const spec = JSON.parse(fs.readFileSync(specFile, "utf8"))

const src = fs.readFileSync(path.join(__dirname, "../qml/js/Modules.js"), "utf8").replace(/^\.pragma.*$/m, "")
const M = new Function(src + "\nreturn { collections: collections, modules: modules }")()

// --- sample values, as the editors produce them ---------------------------
function sample(f) {
    if (f.example !== undefined) return f.example
    switch (f.type) {
    case "decimal": return "12.50"
    case "number": case "money": return 1.5
    case "integer": return 2
    case "cents": return 150
    case "date": return "2026-12-20"
    case "time": return "10:30"
    case "datetime": return f.utc ? "2026-12-20T09:30:00Z" : "2026-12-20T10:30"
    case "bool": return true
    case "flag": return 1
    case "color": return "#3366cc"
    case "enum": return f.options && f.options.length ? f.options[0].value : "x"
    case "remoteEnum": return !f.valueField || f.valueField === "id" || /_id$/.test(f.valueField) ? 1 : "x"
    case "member": return 1
    case "members": return [1]
    case "url": return "https://example.org/x"
    case "email": return "test@example.org"
    case "phone": return "+34600000000"
    case "password": return "Test-password-123"
    case "json": return {}
    case "multiline": return "Line one\nLine two"
    case "file": return "data:text/plain;base64,dGVzdA=="
    default: return "YuvoFish test"
    }
}

// --- schema helpers -------------------------------------------------------
function deref(s) {
    let guard = 0
    while (s && s.$ref && guard++ < 20) {
        const parts = s.$ref.replace(/^#\//, "").split("/")
        let t = spec
        for (const p of parts) t = t && t[p.replace(/~1/g, "/").replace(/~0/g, "~")]
        s = t
    }
    return s
}

function typeOf(v) {
    if (v === null) return "null"
    if (Array.isArray(v)) return "array"
    if (typeof v === "number") return Number.isInteger(v) ? "integer" : "number"
    return typeof v
}

const FORMATS = {
    "date": /^\d{4}-\d{2}-\d{2}$/,
    "date-time": /^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}(:\d{2}(\.\d+)?)?(Z|[+-]\d{2}:\d{2})$/,
    "time": /^\d{2}:\d{2}(:\d{2})?$/,
    "email": /^[^@\s]+@[^@\s]+$/,
    "uri": /^[a-z][a-z0-9+.-]*:/i
}

// Returns a list of "where: problem" strings.
function validate(v, s, where) {
    s = deref(s)
    if (!s) return []
    let out = []
    if (s.allOf) for (const sub of s.allOf) out = out.concat(validate(v, sub, where))
    for (const key of ["oneOf", "anyOf"]) {
        if (!s[key]) continue
        const ok = s[key].some(sub => validate(v, sub, where).length === 0)
        if (!ok) out.push(where + ": matches none of " + key + " (" + s[key].map(x => { x = deref(x); return x.type || (x.enum ? "enum" : "?") }).join("/") + ")")
    }
    if (v === null) {
        if (s.nullable || (Array.isArray(s.type) && s.type.indexOf("null") >= 0) || s.type === "null") return out
        if (s.type) out.push(where + ": null not allowed")
        return out
    }
    if (s.type) {
        const types = Array.isArray(s.type) ? s.type : [s.type]
        const t = typeOf(v)
        const ok = types.some(x => x === t || (x === "number" && t === "integer"))
        if (!ok) { out.push(where + ": is " + t + " " + JSON.stringify(v) + ", expected " + types.join("|")); return out }
    }
    if (s.enum && s.enum.indexOf(v) < 0) out.push(where + ": " + JSON.stringify(v) + " not in " + JSON.stringify(s.enum))
    if (s.const !== undefined && s.const !== v) out.push(where + ": must be " + JSON.stringify(s.const))
    if (typeof v === "string") {
        if (s.format && FORMATS[s.format] && !FORMATS[s.format].test(v)) out.push(where + ": " + JSON.stringify(v) + " is not format " + s.format)
        if (s.pattern) { try { if (!new RegExp(s.pattern, "u").test(v)) out.push(where + ": " + JSON.stringify(v) + " does not match " + s.pattern) } catch (e) {} }
        if (s.maxLength !== undefined && v.length > s.maxLength) out.push(where + ": longer than " + s.maxLength)
        if (s.minLength !== undefined && v.length < s.minLength) out.push(where + ": shorter than " + s.minLength)
    }
    if (typeof v === "number") {
        if (s.minimum !== undefined && v < s.minimum) out.push(where + ": below " + s.minimum)
        if (s.maximum !== undefined && v > s.maximum) out.push(where + ": above " + s.maximum)
    }
    if (Array.isArray(v) && s.items) v.forEach((x, i) => { out = out.concat(validate(x, s.items, where + "[" + i + "]")) })
    if (typeOf(v) === "object" && (s.properties || s.required || s.additionalProperties !== undefined)) {
        const props = s.properties || {}
        for (const r of s.required || []) if (!(r in v)) out.push(where + "." + r + ": required by the server, the form does not send it")
        for (const k of Object.keys(v)) {
            if (props[k]) out = out.concat(validate(v[k], props[k], where + "." + k))
            else if (s.additionalProperties === false) out.push(where + "." + k + ": unknown to the server")
            else if (typeof s.additionalProperties === "object") out = out.concat(validate(v[k], s.additionalProperties, where + "." + k))
        }
    }
    return out
}

// The operation for a concrete app path like "/api/v1/contacts/{id}".
function findOperation(method, p) {
    p = p.split("?")[0]
    const norm = x => x.replace(/\{[^}]+\}/g, "{}").replace(/\/$/, "")
    for (const key of Object.keys(spec.paths)) {
        if (norm(key) === norm(p)) return { key: key, op: spec.paths[key][method.toLowerCase()] }
    }
    return null
}

function requestSchema(op) {
    const rb = deref(op && op.requestBody)
    if (!rb || !rb.content) return null
    const c = rb.content["application/json"] || rb.content[Object.keys(rb.content)[0]]
    return c && c.schema
}

// What a stored record carries for fields the forms keep on update.
const KEPT_SAMPLES = { split_method: "equal", participants: [1], splits: [], converted_amount: null,
    converted_currency: "EUR", exchange_snapshot: null }

let problems = 0, checked = 0
function check(label, method, p, fields, base, isNew) {
    const found = findOperation(method, p)
    if (!found) { problems++; console.log("MISSING  " + label + ": " + method + " " + p + " is not a route of the server"); return }
    if (!found.op) { problems++; console.log("METHOD   " + label + ": " + method + " " + found.key + " is not offered (" + Object.keys(spec.paths[found.key]).join(", ") + ")"); return }
    const schema = requestSchema(found.op)
    const body = {}
    for (const k in base || {}) {
        const v = base[k]
        const m = typeof v === "string" && v.match(/^\{(\w+)\}$/)
        body[k] = !m ? v : m[1] === "tz" ? "Europe/Madrid" : m[1] === "server" ? "https://example.org" : 1
    }
    for (const f of fields || []) {
        if (f.createOnly && !isNew) continue
        body[f.key] = sample(f)
        if (f.type === "file" && f.nameKey) body[f.nameKey] = "test.txt"
    }
    checked++
    if (!schema) {
        if (Object.keys(body).length && method !== "GET" && method !== "DELETE") { console.log("NOBODY   " + label + ": " + method + " " + found.key + " takes no JSON body, the app sends " + Object.keys(body).join(", ")) }
        else if (showAll) console.log("ok       " + label)
        return
    }
    // A PATCH may send part of the fields: drop "required" there. A PUT
    // replaces the record and keeps them.
    let s = deref(schema)
    if (!isNew && method === "PATCH" && s.required) s = Object.assign({}, s, { required: [] })
    const errs = validate(body, s, "body")
    if (errs.length) { problems += errs.length; console.log("INVALID  " + label + ": " + method + " " + found.key); errs.forEach(e => console.log("           " + e)) }
    else if (showAll) console.log("ok       " + label)
}

for (const key of Object.keys(M.collections)) {
    const c = M.collections[key]
    if (c.list) {
        const f = findOperation("GET", c.list)
        if (!f || !f.op) { problems++; console.log("MISSING  " + key + " list: GET " + c.list) }
    }
    // A collection without fields creates through the JSON editor.
    if (c.create && c.fields) check(key + " create", "POST", c.create, c.fields, c.createBody, true)
    // keepOnUpdate fields come back from the record as they were.
    if (c.update && c.fields) {
        const kept = {}
        for (const k of c.keepOnUpdate || []) kept[k] = KEPT_SAMPLES[k]
        check(key + " update", c.update.method || "PUT", c.update.path, c.fields, kept, c.update.full === true)
    }
    if (c.remove) {
        const f = findOperation("DELETE", c.remove)
        if (!f || !f.op) { problems++; console.log("MISSING  " + key + " remove: DELETE " + c.remove) }
    }
    for (const group of ["listActions", "itemActions"]) {
        for (const a of c[group] || []) {
            const body = a.bodyFrom || (a.body !== undefined ? a.body : null)
            if (a.fields || body) check(key + " " + group + " \"" + a.label + "\"", a.method, a.path, a.fields, body, true)
            else {
                const f = findOperation(a.method, a.path)
                if (!f || !f.op) { problems++; console.log("MISSING  " + key + " \"" + a.label + "\": " + a.method + " " + a.path) }
            }
        }
    }
}
// The pages with their own dialogs: the bodies they build, as in the QML
// (keep in step with EventEditDialog, TaskEditDialog, MealEditDialog,
// NoteEditDialog, RecipeEditDialog, ShoppingListPage, ShoppingListsPage,
// TaskPage, MealsPage and NotesPage).
const event = { title: "Test", all_day: false, start_datetime: "2026-12-20T10:00", end_datetime: "2026-12-20T11:00",
    location: "Home", description: "Notes", visibility: "all", assigned_to: [1], countdown: false, color: "#3366cc" }
const allDayEvent = Object.assign({}, event, { all_day: true, start_datetime: "2026-12-20", end_datetime: null, assigned_to: null, color: null })
const task = { title: "Test", description: null, priority: "none", start_date: null, due_date: "2026-12-20",
    due_time: "10:00", assigned_to: [1], tags: ["a"], points: 0, visibility: "all", is_recurring: true,
    recurrence_rule: "FREQ=WEEKLY;INTERVAL=1", recurrence_from_completion: false }
const pages = [
    ["calendar create", "POST", "/api/v1/calendar", event, true],
    ["calendar create all-day", "POST", "/api/v1/calendar", allDayEvent, true],
    ["calendar update", "PUT", "/api/v1/calendar/{id}", event, false],
    ["calendar occurrence", "PUT", "/api/v1/calendar/{id}/occurrences/{rid}", event, false],
    ["calendar following", "PUT", "/api/v1/calendar/{id}/occurrences/{rid}/following", event, false],
    ["task create", "POST", "/api/v1/tasks", task, true],
    ["task update", "PUT", "/api/v1/tasks/{id}", task, false],
    ["task status", "PATCH", "/api/v1/tasks/{id}/status", { status: "done" }, true],
    ["task archive", "PATCH", "/api/v1/tasks/{id}/archive", { archived: true }, true],
    ["task comment", "POST", "/api/v1/tasks/{id}/comments", { comment: "Hi" }, true],
    ["task checklist", "PATCH", "/api/v1/tasks/{id}/check", { line: 1, checked: true, expect: "- [ ] x" }, true],
    ["meal create", "POST", "/api/v1/meals", { date: "2026-12-20", meal_type: "dinner", title: "Soup", notes: null, recipe_url: null, recipe_id: null, cook_user_id: null }, true],
    ["meal update", "PUT", "/api/v1/meals/{id}", { date: "2026-12-20", meal_type: "lunch", title: "Soup", notes: "x", recipe_url: "https://example.org", recipe_id: 1, cook_user_id: 1 }, false],
    ["week to shopping", "POST", "/api/v1/meals/week-to-shopping-list", { week: "2026-12-14", listId: 1 }, true],
    ["meal to shopping", "POST", "/api/v1/meals/{id}/to-shopping-list", { listId: 1 }, true],
    ["note create", "POST", "/api/v1/notes", { title: null, content: "Text", color: null, category_ids: [], visibility: "all", pinned: 0 }, true],
    ["note update", "PUT", "/api/v1/notes/{id}", { title: "T", content: "Text", color: "#3366cc", category_ids: [1], visibility: "private", pinned: 1 }, false],
    ["note pin", "PATCH", "/api/v1/notes/{id}/pin", { pinned: 1 }, true],
    ["recipe create", "POST", "/api/v1/recipes", { title: "Soup", notes: null, recipe_url: null, meal_types: ["dinner"], servings: 4,
        ingredients: [{ name: "Water", quantity: "1 l", category: null }] }, true],
    ["recipe update", "PUT", "/api/v1/recipes/{id}", { title: "Soup", notes: "x", recipe_url: "https://example.org", meal_types: [], servings: null, ingredients: [] }, false],
    ["recipe to shopping", "POST", "/api/v1/recipes/{id}/to-shopping-list", { listId: 1, ingredientIds: [1], quantities: ["2 kg"] }, true],
    ["shopping list create", "POST", "/api/v1/shopping", { name: "Weekly" }, true],
    ["shopping list rename", "PUT", "/api/v1/shopping/{id}", { name: "Weekly" }, false],
    ["shopping item add", "POST", "/api/v1/shopping/{id}/items", { name: "flour", quantity: "2 kg" }, true],
    ["shopping item check", "PATCH", "/api/v1/shopping/items/{id}", { is_checked: 1 }, false],
]
for (const [label, method, p, body, isNew] of pages) {
    const found = findOperation(method, p)
    if (!found || !found.op) { problems++; console.log("MISSING  page " + label + ": " + method + " " + p); continue }
    checked++
    let sch = deref(requestSchema(found.op))
    if (!sch) { if (showAll) console.log("ok       page " + label + " (no body schema)"); continue }
    if (!isNew && method === "PATCH" && sch.required) sch = Object.assign({}, sch, { required: [] })
    const errs = validate(body, sch, "body")
    if (errs.length) { problems += errs.length; console.log("INVALID  page " + label + ": " + method + " " + found.key); errs.forEach(e => console.log("           " + e)) }
    else if (showAll) console.log("ok       page " + label)
}

console.log("\n" + checked + " forms checked, " + problems + " problem(s)")
process.exit(problems ? 1 : 0)
