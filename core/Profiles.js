.pragma library

// Pure logic for theme presets and workspace profiles. Imported files are
// untrusted: every field is validated, unknown keys are dropped.

var FORMAT = "monarch-profile"
var VERSION = 1
var MAX_PROFILES = 20
var MAX_LAYOUT = 262144

// The design tokens a theme/profile may carry (same ranges as Settings.set).
var TOKENS = {
    theme:             { type: "enum", values: ["monarch", "glass"] },
    accent:            { type: "color" },
    frameThickness:    { type: "num", min: 4, max: 40 },
    frameRounding:     { type: "num", min: 0, max: 120 },
    gap:               { type: "num", min: 0, max: 120 },
    flare:             { type: "num", min: 0, max: 120 },
    shellTransparency: { type: "num", min: 0, max: 1 },
    popupDuration:     { type: "num", min: 120, max: 900 },
    bounceStrength:    { type: "num", min: 0, max: 2 },
    bounceWobble:      { type: "num", min: 0, max: 1 },
    bounceSpeed:       { type: "num", min: 0.5, max: 2 },
    reduceMotion:      { type: "bool" },
    hideContour:       { type: "bool" },
    materialShapes:    { type: "bool" }
}

var BASE = { theme: "monarch", accent: "#9bb4ff", frameThickness: 12, frameRounding: 34, gap: 38, flare: 46,
             shellTransparency: 0, popupDuration: 380, bounceStrength: 1, bounceWobble: 0.5, bounceSpeed: 1,
             reduceMotion: false, hideContour: false, materialShapes: true }

function withBase(over) { var o = {}; for (var k in BASE) o[k] = BASE[k]; for (var j in over) o[j] = over[j]; return o }

var PRESETS = [
    { key: "monarch",  label: "Monarch",  tokens: withBase({}) },
    { key: "glass",    label: "Glass",    tokens: withBase({ theme: "glass", shellTransparency: 0.15 }) },
    { key: "midnight", label: "Midnight", tokens: withBase({ accent: "#c084fc", frameRounding: 40 }) },
    { key: "ember",    label: "Ember",    tokens: withBase({ accent: "#ff6b7a", frameThickness: 10, flare: 36 }) },
    { key: "forest",   label: "Forest",   tokens: withBase({ accent: "#7ee0a2", frameRounding: 28 }) },
    { key: "minimal",  label: "Minimal",  tokens: withBase({ frameThickness: 6, frameRounding: 18, gap: 24, flare: 24, bounceStrength: 0.4 }) }
]

function preset(key) {
    for (var i = 0; i < PRESETS.length; i++) if (PRESETS[i].key === key) return PRESETS[i]
    return null
}

function sanitizeTokens(obj) {
    var out = {}
    if (!obj || typeof obj !== "object") return out
    for (var k in TOKENS) {
        if (!(k in obj)) continue
        var spec = TOKENS[k], v = obj[k]
        if (spec.type === "bool") { if (typeof v === "boolean") out[k] = v }
        else if (spec.type === "enum") { if (spec.values.indexOf(v) >= 0) out[k] = v }
        else if (spec.type === "color") { if (/^#[0-9a-fA-F]{6}$/.test(String(v))) out[k] = String(v) }
        else { var n = Number(v); if (v !== "" && v !== null && isFinite(n)) out[k] = Math.max(spec.min, Math.min(spec.max, n)) }
    }
    return out
}

function validName(name) {
    var n = String(name === undefined || name === null ? "" : name).trim()
    return n.length >= 1 && n.length <= 40 && !/[\u0000-\u001f]/.test(n) ? n : ""
}

function safePath(p) {
    return typeof p === "string" && p.length < 1024 && p.charAt(0) === "/" && p.indexOf("..") < 0 && !/[\u0000-\u001f]/.test(p)
}

function sanitizeWallpapers(obj) {
    var out = {}
    if (!obj || typeof obj !== "object") return out
    for (var m in obj) if (m.length < 64 && safePath(obj[m])) out[m] = obj[m]
    return out
}

function sanitizePfp(p) {
    return typeof p === "string" && safePath(p) && /\.(png|jpe?g|webp|bmp)$/i.test(p) ? p : ""
}

// layout: LayoutIO JSON text or "" (not included). Its content is validated by
// LayoutIO.parse when applied; here only type and size.
function makeProfile(name, tokens, layout, wallpapers, now, pfp) {
    var n = validName(name)
    if (!n) return null
    return { name: n, tokens: sanitizeTokens(tokens),
             layout: typeof layout === "string" && layout.length <= MAX_LAYOUT ? layout : "",
             wallpapers: sanitizeWallpapers(wallpapers), savedAt: now || "",
             pfp: sanitizePfp(pfp) }
}

function serializeProfile(p) {
    return JSON.stringify({ format: FORMAT, version: VERSION, profile: p }, null, 2)
}

// Returns { ok, error, profile, warnings }.
function parseProfile(text) {
    var res = { ok: false, error: "", profile: null, warnings: [] }
    var doc
    try { doc = JSON.parse(text) } catch (e) { res.error = "not valid JSON"; return res }
    if (!doc || doc.format !== FORMAT) { res.error = "not a Monarch profile file"; return res }
    if (typeof doc.version !== "number" || doc.version > VERSION) { res.error = "unsupported profile version"; return res }
    var raw = doc.profile
    if (!raw || typeof raw !== "object") { res.error = "missing profile"; return res }
    var p = makeProfile(raw.name, raw.tokens, raw.layout, raw.wallpapers, raw.savedAt, raw.pfp)
    if (!p) { res.error = "invalid profile name"; return res }
    var dropped = Object.keys(raw.tokens || {}).length - Object.keys(p.tokens).length
    if (dropped > 0) res.warnings.push(dropped + " invalid or unknown theme value(s) ignored.")
    if (typeof raw.layout === "string" && raw.layout.length > MAX_LAYOUT) res.warnings.push("Layout too large, ignored.")
    if (raw.pfp && !p.pfp) res.warnings.push("Invalid profile picture path ignored.")
    res.ok = true; res.profile = p
    return res
}

function find(list, name) {
    for (var i = 0; i < list.length; i++) if (list[i].name === name) return list[i]
    return null
}

function uniqueName(list, name) {
    if (!find(list, name)) return name
    for (var i = 2; i < 100; i++) { var c = name.slice(0, 36) + " " + i; if (!find(list, c)) return c }
    return name
}

// Replaces a profile of the same name, else appends. Returns null when full.
function upsert(list, profile) {
    var out = list.filter(function (p) { return p.name !== profile.name })
    if (out.length >= MAX_PROFILES) return null
    out.push(profile)
    return out
}

function remove(list, name) { return list.filter(function (p) { return p.name !== name }) }

// Store file: { version, active, profiles }. Corrupt input yields an empty store.
function parseStore(text) {
    var out = { active: "", profiles: [] }
    try {
        var d = JSON.parse(text)
        if (!d || !Array.isArray(d.profiles)) return out
        d.profiles.forEach(function (r) {
            var p = r && makeProfile(r.name, r.tokens, r.layout, r.wallpapers, r.savedAt, r.pfp)
            if (p && !find(out.profiles, p.name) && out.profiles.length < MAX_PROFILES) out.profiles.push(p)
        })
        if (typeof d.active === "string" && find(out.profiles, d.active)) out.active = d.active
    } catch (e) {}
    return out
}

function storeText(active, profiles) { return JSON.stringify({ version: VERSION, active: active, profiles: profiles }, null, 2) }

if (typeof module !== "undefined") module.exports = {
    TOKENS: TOKENS, PRESETS: PRESETS, preset: preset, sanitizeTokens: sanitizeTokens, validName: validName,
    sanitizeWallpapers: sanitizeWallpapers, sanitizePfp: sanitizePfp, makeProfile: makeProfile, serializeProfile: serializeProfile,
    parseProfile: parseProfile, find: find, uniqueName: uniqueName, upsert: upsert, remove: remove,
    parseStore: parseStore, storeText: storeText, MAX_PROFILES: MAX_PROFILES
}
