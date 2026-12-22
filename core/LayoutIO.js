.pragma library

// Import/export of desktop widget layouts. Pure and defensive: imported files
// are untrusted, so every field is validated and unknown widgets are reported
// instead of silently dropped or trusted.

var FORMAT = "monarch-widget-layout"
var VERSION = 1

function isObj(v) { return v && typeof v === "object" && !Array.isArray(v) }

function serialize(instances, screens, now) {
    var items = []
    for (var i = 0; i < instances.length; i++) {
        var s = instances[i]
        items.push({
            widgetId: s.widgetId, screen: s.screen,
            x: s.x, y: s.y, w: s.w, h: s.h,
            settings: JSON.parse(JSON.stringify(s.settings || {}))
        })
    }
    var screenInfo = []
    for (var j = 0; j < screens.length; j++)
        screenInfo.push({ name: screens[j].name, width: screens[j].width, height: screens[j].height })
    return JSON.stringify({
        format: FORMAT, version: VERSION,
        exportedAt: now || "", screens: screenInfo, instances: items
    }, null, 2)
}

// ctx: { widgetIds: [string], screens: [string] }
// Returns { ok, error, instances, skipped: [{index, reason}], warnings: [string] }
function parse(text, ctx) {
    var res = { ok: false, error: "", instances: [], skipped: [], warnings: [] }
    var doc
    try { doc = JSON.parse(text) } catch (e) { res.error = "Not valid JSON: " + e.message; return res }
    if (!isObj(doc) || doc.format !== FORMAT) { res.error = "Not a Monarch widget layout file."; return res }
    if (typeof doc.version !== "number" || doc.version > VERSION) {
        res.error = "Layout was made by a newer Monarch (version " + doc.version + "); this build reads up to " + VERSION + "."
        return res
    }
    if (!Array.isArray(doc.instances)) { res.error = "Layout has no instances list."; return res }
    if (doc.instances.length > 200) { res.error = "Layout has too many widgets (" + doc.instances.length + ")."; return res }

    var fallbackScreen = ctx.screens.length > 0 ? ctx.screens[0] : ""
    var remapped = {}
    for (var i = 0; i < doc.instances.length; i++) {
        var raw = doc.instances[i]
        if (!isObj(raw)) { res.skipped.push({ index: i, reason: "not an object" }); continue }
        if (typeof raw.widgetId !== "string" || ctx.widgetIds.indexOf(raw.widgetId) < 0) {
            res.skipped.push({ index: i, reason: "unknown widget '" + raw.widgetId + "'" })
            continue
        }
        var screen = typeof raw.screen === "string" ? raw.screen : ""
        if (ctx.screens.indexOf(screen) < 0) {
            remapped[screen || "(none)"] = true
            screen = fallbackScreen
        }
        res.instances.push({
            widgetId: raw.widgetId, screen: screen,
            x: Number(raw.x), y: Number(raw.y), w: Number(raw.w), h: Number(raw.h),
            settings: isObj(raw.settings) ? raw.settings : {}
        })
    }
    for (var name in remapped)
        res.warnings.push("Monitor '" + name + "' not found; its widgets moved to " + (fallbackScreen || "no monitor") + ".")
    if (res.skipped.length > 0)
        res.warnings.push(res.skipped.length + " entr" + (res.skipped.length === 1 ? "y was" : "ies were") + " skipped.")
    res.ok = true
    return res
}

if (typeof module !== "undefined") module.exports = { serialize: serialize, parse: parse, FORMAT: FORMAT, VERSION: VERSION }
