.pragma library

// Pure helpers for the Hyprland Control Center and Config Studio.
// No Hyprland API is assumed here: options are addressed by their
// `hyprctl getoption` / `hyprctl keyword` names, and every value is read back
// from the compositor. Whether a keyword is accepted is decided at runtime
// (the compositor's reply), never assumed.

// type: int | float | bool | color. `group` drives the Control Center layout.
var OPTIONS = [
    { key: "general:gaps_in",        label: "Inner gaps",     type: "int",   min: 0, max: 60, group: "Layout" },
    { key: "general:gaps_out",       label: "Outer gaps",     type: "int",   min: 0, max: 120, group: "Layout" },
    { key: "general:border_size",    label: "Border size",    type: "int",   min: 0, max: 10, group: "Layout" },
    { key: "decoration:rounding",    label: "Rounding",       type: "int",   min: 0, max: 50, group: "Decoration" },
    { key: "decoration:active_opacity",   label: "Active opacity",   type: "float", min: 0.1, max: 1, group: "Decoration" },
    { key: "decoration:inactive_opacity", label: "Inactive opacity", type: "float", min: 0.1, max: 1, group: "Decoration" },
    { key: "decoration:blur:enabled", label: "Blur",          type: "bool",  group: "Decoration" },
    { key: "decoration:blur:size",   label: "Blur size",      type: "int",   min: 1, max: 20, group: "Decoration" },
    { key: "decoration:blur:passes", label: "Blur passes",    type: "int",   min: 1, max: 8, group: "Decoration" },
    { key: "decoration:shadow:enabled", label: "Shadows",     type: "bool",  group: "Decoration" },
    { key: "animations:enabled",     label: "Animations",     type: "bool",  group: "Animations" },
    { key: "input:sensitivity",      label: "Pointer sensitivity", type: "float", min: -1, max: 1, group: "Input" },
    { key: "input:follow_mouse",     label: "Follow mouse (0-3)", type: "int", min: 0, max: 3, group: "Input" },
    { key: "input:touchpad:natural_scroll", label: "Natural scroll", type: "bool", group: "Input" }
]

function find(key) {
    for (var i = 0; i < OPTIONS.length; i++) if (OPTIONS[i].key === key) return OPTIONS[i]
    return null
}

// Returns { ok, value, error }. The value is normalised to what `hyprctl
// keyword` expects (ints, floats, 0/1 for bool).
function validate(key, raw) {
    var o = find(key)
    if (!o) return { ok: false, error: "unknown option " + key }
    if (o.type === "bool") {
        if (raw === true || raw === 1 || raw === "1" || raw === "true") return { ok: true, value: 1 }
        if (raw === false || raw === 0 || raw === "0" || raw === "false") return { ok: true, value: 0 }
        return { ok: false, error: key + " must be a boolean" }
    }
    var n = Number(raw)
    if (raw === "" || raw === null || !isFinite(n)) return { ok: false, error: key + " must be a number" }
    if (o.type === "int") n = Math.round(n)
    if (n < o.min || n > o.max) return { ok: false, error: key + " must be between " + o.min + " and " + o.max }
    return { ok: true, value: n }
}

// `hyprctl getoption <k> -j` -> JSON with one of int/float/str/custom. Returns
// null when the option is unknown to this Hyprland build.
function parseOption(text) {
    var j
    try { j = JSON.parse(text) } catch (e) { return null }
    if (!j || j.error) return null
    if (j.int !== undefined) return j.int
    if (j.float !== undefined) return j.float
    if (j.str !== undefined) return j.str
    return null
}

// `hyprctl keyword` prints "ok" on success; anything else is an error.
function keywordOk(output) { return String(output).trim() === "ok" }

// Overrides are stored as { "general:gaps_in": 5 }. Drop anything stale or
// invalid so a bad file can never push junk into the compositor.
function sanitizeOverrides(obj) {
    var out = {}
    if (!obj || typeof obj !== "object") return out
    for (var k in obj) {
        var r = validate(k, obj[k])
        if (r.ok) out[k] = r.value
    }
    return out
}

// Lua snippet for `hyprctl eval`. ASSUMPTION (unverified API): Hyprland's Lua
// config exposes hl.config{ section = { key = value } }. The caller must read
// the value back and treat a mismatch as failure. Nested keys become nested
// tables: "decoration:blur:size" -> { decoration = { blur = { size = 6 } } }.
function luaFor(key, value) {
    var o = find(key)
    if (!o || !validate(key, value).ok) return null
    var v = o.type === "bool" ? (Number(value) ? "true" : "false") : String(Number(value))
    var parts = key.split(":"), open = "", close = ""
    for (var i = 0; i < parts.length - 1; i++) { open += parts[i] + " = { "; close += " }" }
    return "hl.config({ " + open + parts[parts.length - 1] + " = " + v + close + " })"
}

// ---- Config file safety ---------------------------------------------------

// Cheap, non-cryptographic fingerprint for external-modification detection.
function fingerprint(text) {
    var h = 5381
    for (var i = 0; i < text.length; i++) h = ((h << 5) + h + text.charCodeAt(i)) | 0
    return (h >>> 0).toString(16) + ":" + text.length
}

// True when the file on disk no longer matches what the editor loaded.
function externallyModified(loadedFingerprint, diskText) {
    return fingerprint(diskText) !== loadedFingerprint
}

// Line diff (LCS). Returns [{ t: " "|"+"|"-", s: line }].
function diff(a, b) {
    var x = a.split("\n"), y = b.split("\n")
    var n = x.length, m = y.length, i, j
    var L = []
    for (i = 0; i <= n; i++) { L.push(new Array(m + 1).fill(0)) }
    for (i = n - 1; i >= 0; i--)
        for (j = m - 1; j >= 0; j--)
            L[i][j] = x[i] === y[j] ? L[i + 1][j + 1] + 1 : Math.max(L[i + 1][j], L[i][j + 1])
    var out = []
    i = 0; j = 0
    while (i < n && j < m) {
        if (x[i] === y[j]) { out.push({ t: " ", s: x[i] }); i++; j++ }
        else if (L[i + 1][j] >= L[i][j + 1]) { out.push({ t: "-", s: x[i++] }) }
        else { out.push({ t: "+", s: y[j++] }) }
    }
    while (i < n) out.push({ t: "-", s: x[i++] })
    while (j < m) out.push({ t: "+", s: y[j++] })
    return out
}

function changedLines(d) {
    var c = 0
    for (var i = 0; i < d.length; i++) if (d[i].t !== " ") c++
    return c
}

// Heuristic Lua sanity check: unbalanced (), {}, [] and unterminated strings
// or long comments. It is NOT a Lua parser and cannot prove a file is valid;
// the editor says so. Returns [{ line, message }].
function lintLua(text) {
    var issues = [], stack = [], line = 1, i = 0, n = text.length
    var pairs = { ")": "(", "}": "{", "]": "[" }
    while (i < n) {
        var c = text[i]
        if (c === "\n") { line++; i++; continue }
        if (c === "-" && text[i + 1] === "-") {
            var lm = /^--\[(=*)\[/.exec(text.slice(i, i + 40))
            if (lm) {
                var close = "]" + lm[1] + "]", e = text.indexOf(close, i)
                if (e < 0) { issues.push({ line: line, message: "unterminated long comment" }); return issues }
                line += (text.slice(i, e).match(/\n/g) || []).length
                i = e + close.length; continue
            }
            while (i < n && text[i] !== "\n") i++
            continue
        }
        var ls = /^\[(=*)\[/.exec(text.slice(i, i + 40))
        if (c === "[" && ls) {
            var cl = "]" + ls[1] + "]", e2 = text.indexOf(cl, i)
            if (e2 < 0) { issues.push({ line: line, message: "unterminated long string" }); return issues }
            line += (text.slice(i, e2).match(/\n/g) || []).length
            i = e2 + cl.length; continue
        }
        if (c === '"' || c === "'") {
            var q = c, startLine = line; i++
            while (i < n && text[i] !== q && text[i] !== "\n") { if (text[i] === "\\") i++; i++ }
            if (i >= n || text[i] === "\n") { issues.push({ line: startLine, message: "unterminated string" }); }
            i++; continue
        }
        if (c === "(" || c === "{" || c === "[") stack.push({ c: c, line: line })
        else if (pairs[c]) {
            var top = stack.pop()
            if (!top || top.c !== pairs[c]) issues.push({ line: line, message: "unexpected '" + c + "'" })
        }
        i++
    }
    for (var k = 0; k < stack.length; k++) issues.push({ line: stack[k].line, message: "unclosed '" + stack[k].c + "'" })
    return issues
}

// Backup file name for a config path at a given time (ms).
function backupName(path, ms) {
    var d = new Date(ms), p = function (v) { return (v < 10 ? "0" : "") + v }
    return path.split("/").pop() + "." + d.getUTCFullYear() + p(d.getUTCMonth() + 1) + p(d.getUTCDate())
        + "-" + p(d.getUTCHours()) + p(d.getUTCMinutes()) + p(d.getUTCSeconds()) + ".bak"
}

// Only files inside the Hyprland config directory (no traversal) are editable.
function isEditablePath(dir, path) {
    if (path.indexOf("..") >= 0) return false
    return path.indexOf(dir.replace(/\/+$/, "") + "/") === 0
        && /\.(lua|conf)$/.test(path)
}

if (typeof module !== "undefined") module.exports = {
    OPTIONS: OPTIONS, find: find, validate: validate, parseOption: parseOption,
    keywordOk: keywordOk, luaFor: luaFor, sanitizeOverrides: sanitizeOverrides,
    fingerprint: fingerprint, externallyModified: externallyModified,
    diff: diff, changedLines: changedLines, lintLua: lintLua,
    backupName: backupName, isEditablePath: isEditablePath
}
