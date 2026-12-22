.pragma library

// Pure launcher logic: fuzzy matching, ranking with recents, a safe
// calculator (no eval), web-search URLs.

// Subsequence fuzzy score; -1 when `q` is not a subsequence of `text`.
// Rewards prefix, word starts and consecutive runs; penalises gaps.
function fuzzy(q, text) {
    q = String(q).toLowerCase(); text = String(text).toLowerCase()
    if (!q) return 0
    var score = 0, ti = 0, run = 0
    for (var qi = 0; qi < q.length; qi++) {
        var found = text.indexOf(q[qi], ti)
        if (found < 0) return -1
        var wordStart = found === 0 || " -_./".indexOf(text[found - 1]) >= 0
        run = found === ti && qi > 0 ? run + 1 : 0
        score += 10 + (wordStart ? 8 : 0) + run * 5 - Math.min(found - ti, 6)
        ti = found + 1
    }
    if (text.indexOf(q) === 0) score += 25
    else if (text.indexOf(q) > 0) score += 10
    return score
}

// items: [{ title, subtitle, key }]. recents: [key] (most recent first).
function rank(items, query, recents, limit) {
    var out = []
    for (var i = 0; i < items.length; i++) {
        var it = items[i]
        var s = fuzzy(query, it.title)
        if (s < 0) { var d = fuzzy(query, it.subtitle || ""); s = d < 0 ? -1 : Math.floor(d / 3) }
        if (s < 0) continue
        var r = recents.indexOf(it.key)
        if (r >= 0) s += 30 - r * 3
        out.push({ item: it, score: s })
    }
    out.sort(function (a, b) {
        return b.score - a.score || String(a.item.title).localeCompare(String(b.item.title))
    })
    return out.slice(0, limit || 40).map(function (x) { return x.item })
}

// Empty query: recents first (in order), then alphabetical.
function recentsFirst(items, recents, limit) {
    var byKey = {}
    items.forEach(function (it) { byKey[it.key] = it })
    var out = [], seen = {}
    recents.forEach(function (k) { if (byKey[k]) { out.push(byKey[k]); seen[k] = 1 } })
    items.slice().sort(function (a, b) { return String(a.title).localeCompare(String(b.title)) })
        .forEach(function (it) { if (!seen[it.key]) out.push(it) })
    return out.slice(0, limit || 40)
}

function sanitizeRecents(json) {
    try {
        var a = JSON.parse(json)
        if (!Array.isArray(a)) return []
        return a.filter(function (x) { return typeof x === "string" && x.length < 200 }).slice(0, 8)
    } catch (e) { return [] }
}

function pushRecent(list, key) {
    return [key].concat(list.filter(function (k) { return k !== key })).slice(0, 8)
}

// ---- Calculator (shunting-yard). Returns a number, or null if `s` is not a
// math expression with at least one operator/function/constant.
var FUNCS = {
    sqrt: Math.sqrt, sin: Math.sin, cos: Math.cos, tan: Math.tan, abs: Math.abs,
    log: Math.log10, ln: Math.log, round: Math.round, floor: Math.floor, ceil: Math.ceil
}
var CONSTS = { pi: Math.PI, e: Math.E }
var PREC = { "+": 1, "-": 1, "*": 2, "/": 2, "%": 2, "^": 4, "u": 3 }

function calc(s) {
    s = String(s).trim().toLowerCase().replace(/,/g, ".").replace(/×/g, "*").replace(/÷/g, "/")
    if (!s || !/^[0-9a-z+\-*\/%^().\s]+$/.test(s)) return null
    var tokens = [], re = /\s*(\d+\.?\d*|\.\d+|[a-z]+|[-+*\/%^()])/y, m, pos = 0
    while (pos < s.length) {
        re.lastIndex = pos
        m = re.exec(s)
        if (!m) { if (/^\s*$/.test(s.slice(pos))) break; return null }
        tokens.push(m[1]); pos = re.lastIndex
    }
    var out = [], ops = [], prev = null, usedOp = false
    function apply(op) {
        if (op === "u") { if (!out.length) return false; out.push(-out.pop()); return true }
        if (out.length < 2) return false
        var b = out.pop(), a = out.pop(), r
        if (op === "+") r = a + b; else if (op === "-") r = a - b; else if (op === "*") r = a * b
        else if (op === "/") r = a / b; else if (op === "%") r = a % b; else r = Math.pow(a, b)
        out.push(r); return true
    }
    for (var i = 0; i < tokens.length; i++) {
        var t = tokens[i]
        var isNum = /^[\d.]/.test(t)
        if (isNum) { out.push(parseFloat(t)); prev = "n" }
        else if (/^[a-z]+$/.test(t)) {
            if (t in CONSTS) { out.push(CONSTS[t]); prev = "n"; usedOp = true }
            else if (t in FUNCS) { ops.push(t); prev = "f"; usedOp = true }
            else return null
        }
        else if (t === "(") { ops.push("("); prev = "(" }
        else if (t === ")") {
            while (ops.length && ops[ops.length - 1] !== "(") { if (!apply(ops.pop())) return null }
            if (!ops.length) return null
            ops.pop()
            if (ops.length && ops[ops.length - 1] in FUNCS) out.push(FUNCS[ops.pop()](out.pop()))
            prev = "n"
        } else {
            var op = t
            if ((op === "-" || op === "+") && (prev === null || prev === "o" || prev === "(" || prev === "f")) {
                if (op === "+") continue
                op = "u"
            } else usedOp = true
            if (op === "u") usedOp = true
            while (ops.length) {
                var top = ops[ops.length - 1]
                if (top === "(" || top in FUNCS) break
                if (PREC[top] > PREC[op] || (PREC[top] === PREC[op] && op !== "^" && op !== "u")) { if (!apply(ops.pop())) return null }
                else break
            }
            ops.push(op); prev = "o"
        }
    }
    while (ops.length) { var o = ops.pop(); if (o === "(" || o in FUNCS) return null; if (!apply(o)) return null }
    if (out.length !== 1 || !usedOp || !isFinite(out[0])) return null
    return out[0]
}

function formatNumber(n) {
    return String(parseFloat(n.toPrecision(12)))
}

function webUrl(query) { return "https://duckduckgo.com/?q=" + encodeURIComponent(query.trim()) }

if (typeof module !== "undefined") module.exports = {
    fuzzy: fuzzy, rank: rank, recentsFirst: recentsFirst, sanitizeRecents: sanitizeRecents,
    pushRecent: pushRecent, calc: calc, formatNumber: formatNumber, webUrl: webUrl
}
