.pragma library

// Date and formatting helpers shared by all pages. Yuvomi stores calendar
// values as household wall-clock text: "YYYY-MM-DD" or "YYYY-MM-DDTHH:MM".

function pad(n) { return (n < 10 ? "0" : "") + n }

function isoDate(d) {
    if (!d) return ""
    return d.getFullYear() + "-" + pad(d.getMonth() + 1) + "-" + pad(d.getDate())
}

function isoTime(d) {
    if (!d) return ""
    return pad(d.getHours()) + ":" + pad(d.getMinutes())
}

function isoDateTime(d) { return isoDate(d) + "T" + isoTime(d) }

// Local "YYYY-MM-DDTHH:MM" as the UTC stamp some routes require
// ("YYYY-MM-DDTHH:MM:SSZ", no milliseconds).
function utcStamp(local) {
    var d = parse(local)
    return d ? d.toISOString().replace(/\.\d{3}Z$/, "Z") : ""
}

// The next full hour plus n-1 hours: now 10:20, n 1 gives 11:00.
function hoursAhead(n) {
    var d = new Date()
    d.setMinutes(0, 0, 0)
    d.setHours(d.getHours() + n)
    return d
}

// Parses "YYYY-MM-DD", "YYYY-MM-DDTHH:MM[:SS]" or a full ISO stamp into a
// local Date. Text without offset is wall-clock time and stays as it is.
function parse(s) {
    if (!s) return null
    if (s instanceof Date) return s
    s = String(s)
    var m = s.match(/^(\d{4})-(\d{2})-(\d{2})(?:[T ](\d{2}):(\d{2})(?::(\d{2}))?)?/)
    if (!m) return null
    if (/[zZ]|[+-]\d{2}:?\d{2}$/.test(s.substring(10)))
        return new Date(s)
    return new Date(+m[1], +m[2] - 1, +m[3], m[4] ? +m[4] : 0, m[5] ? +m[5] : 0, m[6] ? +m[6] : 0)
}

function hasTime(s) { return !!s && /T\d{2}:\d{2}/.test(String(s)) }

function addDays(d, n) {
    var r = new Date(d.getFullYear(), d.getMonth(), d.getDate(), d.getHours(), d.getMinutes())
    r.setDate(r.getDate() + n)
    return r
}

function addMonths(d, n) {
    return new Date(d.getFullYear(), d.getMonth() + n, 1)
}

function startOfWeek(d) {
    // Monday as the first day, as the Yuvomi web app does.
    var day = (d.getDay() + 6) % 7
    return addDays(new Date(d.getFullYear(), d.getMonth(), d.getDate()), -day)
}

function sameDay(a, b) {
    return a && b && a.getFullYear() === b.getFullYear() && a.getMonth() === b.getMonth() && a.getDate() === b.getDate()
}

function formatDate(s, fmt) {
    var d = parse(s)
    if (!d) return ""
    return Qt.formatDate(d, fmt || Qt.DefaultLocaleShortDate)
}

function formatDateTime(s) {
    var d = parse(s)
    if (!d) return ""
    if (!hasTime(s)) return Qt.formatDate(d, Qt.DefaultLocaleShortDate)
    return Qt.formatDateTime(d, Qt.DefaultLocaleShortDate)
}

// Whether an event covers whole days, for display only: marked all-day, or
// running from midnight to the end of a day, as calendars synced from Google
// often store it ("00:00" to "23:55"/"23:59", or to "00:00" of a later day).
function showsAsAllDay(ev) {
    if (!ev) return false
    if (truthy(ev.all_day)) return true
    var s = String(ev.start_datetime || ""), e = String(ev.end_datetime || "")
    if (!hasTime(s) || s.substring(11, 16) !== "00:00" || !hasTime(e)) return false
    var endTime = e.substring(11, 16)
    if (endTime >= "23:55") return e.substring(0, 10) >= s.substring(0, 10)
    return endTime === "00:00" && e.substring(0, 10) > s.substring(0, 10)
}

// The last day an all-day event covers ("YYYY-MM-DD").
function allDayLastDay(ev) {
    var e = String(ev.end_datetime || ev.start_datetime || "")
    if (hasTime(e) && e.substring(11, 16) === "00:00" && e.substring(0, 10) > String(ev.start_datetime).substring(0, 10))
        return isoDate(addDays(parse(e.substring(0, 10)), -1))
    return e.substring(0, 10)
}

// When an event starts, as shown in lists: just the date for an all-day event.
function formatEventStart(ev) {
    if (!ev) return ""
    if (showsAsAllDay(ev)) return formatDate(ev.start_datetime)
    return formatDateTime(ev.start_datetime)
}

// Only web and mail links leave the app; anything else a record might
// contain (file:, javascript:, intents) is refused.
function safeExternalUrl(u) {
    var s = String(u || "").trim()
    return /^(https?:\/\/|mailto:)/i.test(s) ? s : ""
}

// A copy of a JSON value with anything secret replaced, for the clipboard,
// which every app on the phone can read.
var SECRET_KEY = /(token|secret|password|passwd|credential|csrf|recovery|otp|totp|api_?key|private|cookie|authorization|^key$|^uri$|^qr)/i
function redactSecrets(v) {
    if (v === null || typeof v !== "object") return v
    var out = Array.isArray(v) ? [] : {}
    for (var k in v) {
        if (!v.hasOwnProperty(k)) continue
        out[k] = (!Array.isArray(v) && SECRET_KEY.test(k) && v[k] !== null && v[k] !== "") ? "***" : redactSecrets(v[k])
    }
    return out
}

function formatTime(s) {
    var d = parse(s)
    if (!d || !hasTime(s)) return ""
    return Qt.formatTime(d, "hh:mm")
}

function formatMoney(cents, currency) {
    if (cents === null || cents === undefined || cents === "") return ""
    return Number(cents / 100).toLocaleString(Qt.locale(), "f", 2) + (currency ? " " + currency : "")
}

function formatAmount(v, currency) {
    if (v === null || v === undefined || v === "") return ""
    var n = Number(v)
    if (isNaN(n)) return String(v)
    return n.toLocaleString(Qt.locale(), "f", 2) + (currency ? " " + currency : "")
}

function formatBytes(n) {
    if (!n && n !== 0) return ""
    var units = ["B", "KB", "MB", "GB"]
    var i = 0
    while (n >= 1024 && i < units.length - 1) { n /= 1024; i++ }
    return (i === 0 ? n : n.toFixed(1)) + " " + units[i]
}

// Event start/end both inside one day? Returns the list of days an event
// covers (as "YYYY-MM-DD"), capped, for marking the month grid.
function eventDays(ev, cap) {
    var s = parse(ev.start_datetime)
    if (!s) return []
    var e = parse(ev.end_datetime) || s
    var allDay = ev.all_day === true || ev.all_day === 1
    // An all-day end is exclusive in some sources; keep inclusive days but
    // never spill past an end that sits on midnight.
    if (hasTime(ev.end_datetime) && e.getHours() === 0 && e.getMinutes() === 0 && e > s)
        e = addDays(e, -1)
    var out = []
    var d = new Date(s.getFullYear(), s.getMonth(), s.getDate())
    var last = new Date(e.getFullYear(), e.getMonth(), e.getDate())
    var n = 0
    while (d <= last && n < (cap || 62)) {
        out.push(isoDate(d))
        d = addDays(d, 1)
        n++
    }
    if (allDay && out.length === 0) out.push(isoDate(s))
    return out
}

function truthy(v) { return v === true || v === 1 || v === "1" || v === "true" }

function initials(name) {
    if (!name) return "?"
    var parts = String(name).trim().split(/\s+/)
    var r = parts[0].charAt(0)
    if (parts.length > 1) r += parts[parts.length - 1].charAt(0)
    return r.toUpperCase()
}

function clone(o) { return o === undefined ? undefined : JSON.parse(JSON.stringify(o)) }

function isEmpty(v) { return v === null || v === undefined || v === "" }

// Builds a short, human line from an arbitrary record for generic lists.
function guessTitle(o) {
    if (!o || typeof o !== "object") return String(o)
    var keys = ["title", "name", "display_name", "label", "username", "subject", "original_name", "type_name", "date", "date_key", "id"]
    for (var i = 0; i < keys.length; i++)
        if (!isEmpty(o[keys[i]]) && typeof o[keys[i]] !== "object") return String(o[keys[i]])
    return JSON.stringify(o).substring(0, 60)
}

function guessSubtitle(o) {
    if (!o || typeof o !== "object") return ""
    var keys = ["description", "notes", "note", "quantity", "amount", "date", "due_date", "start_datetime", "url", "email", "phone", "status", "state"]
    var parts = []
    for (var i = 0; i < keys.length && parts.length < 2; i++) {
        var v = o[keys[i]]
        if (!isEmpty(v) && typeof v !== "object" && String(v) !== guessTitle(o)) parts.push(String(v).replace(/\s+/g, " ").substring(0, 80))
    }
    return parts.join(" · ")
}

// Picks the list out of a response: { data: [...] }, [...], or the first
// array-valued field.
function listOf(resp, key) {
    if (!resp) return []
    if (key && resp[key] !== undefined) return listOf(resp[key])
    if (Array.isArray(resp)) return resp
    if (Array.isArray(resp.data)) return resp.data
    if (resp.data && typeof resp.data === "object") {
        for (var k in resp.data) if (Array.isArray(resp.data[k])) return resp.data[k]
    }
    for (var j in resp) if (Array.isArray(resp[j])) return resp[j]
    return []
}

function unwrap(resp) {
    if (resp && typeof resp === "object" && !Array.isArray(resp) && resp.data !== undefined) return resp.data
    return resp
}

function fillPath(path, params) {
    return path.replace(/\{([A-Za-z_]+)\}/g, function (m, k) {
        return params && params[k] !== undefined ? encodeURIComponent(params[k]) : m
    })
}

function queryString(obj) {
    if (!obj) return ""
    var parts = []
    for (var k in obj) {
        var v = obj[k]
        if (v === undefined || v === null || v === "") continue
        if (Array.isArray(v)) {
            for (var i = 0; i < v.length; i++) parts.push(encodeURIComponent(k) + "=" + encodeURIComponent(v[i]))
        } else {
            parts.push(encodeURIComponent(k) + "=" + encodeURIComponent(v))
        }
    }
    return parts.length ? "?" + parts.join("&") : ""
}

// RRULE helpers for the simple repetition choices the editors offer.
function rruleFreq(rule) {
    if (!rule) return ""
    var m = String(rule).match(/FREQ=([A-Z]+)/)
    return m ? m[1] : ""
}

function rruleInterval(rule) {
    var m = String(rule || "").match(/INTERVAL=(\d+)/)
    return m ? +m[1] : 1
}

function buildRrule(freq, interval, until) {
    if (!freq) return null
    var r = "FREQ=" + freq
    if (interval && interval > 1) r += ";INTERVAL=" + interval
    if (until) r += ";UNTIL=" + String(until).replace(/-/g, "") + "T235959Z"
    return r
}

function rruleUntil(rule) {
    var m = String(rule || "").match(/UNTIL=(\d{4})(\d{2})(\d{2})/)
    return m ? m[1] + "-" + m[2] + "-" + m[3] : ""
}
