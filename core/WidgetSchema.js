.pragma library

// Widget configuration schemas (declared in WidgetRegistry). A schema is a
// list of fields:
//   { key, label, type: "bool"|"choice"|"number"|"text"|"shape"|"color", default,
//     options: [{ value, label }]  (choice)
//     values: [string]              (shape)
//     min, max, step, suffix        (number)
//     maxLength                     (text)
//     section                       heading shown above this field
//     when                          show only if it matches, see shown() }
// A color is a theme swatch name (COLORS) or "#rrggbb".
// Keys not in the schema (background, shape...) are shell-level and pass
// through untouched.

function field(schema, key) {
    for (var i = 0; schema && i < schema.length; i++)
        if (schema[i].key === key) return schema[i]
    return null
}

var COLORS = ["accent", "secondary", "text", "muted", "surface", "success", "warning", "danger"]

function coerceValue(f, value) {
    if (f.type === "shape") return f.values.indexOf(value) >= 0 ? value : f.default
    if (f.type === "color") {
        if (COLORS.indexOf(value) >= 0) return value
        return typeof value === "string" && /^#[0-9a-fA-F]{6}$/.test(value) ? value : f.default
    }
    if (f.type === "bool") return value === undefined ? !!f.default : !!value
    if (f.type === "number") {
        var n = Number(value)
        if (!isFinite(n)) return f.default
        if (f.min !== undefined) n = Math.max(f.min, n)
        if (f.max !== undefined) n = Math.min(f.max, n)
        if (f.step > 0) n = Math.round(n / f.step) * f.step
        return n
    }
    if (f.type === "choice") {
        for (var i = 0; i < f.options.length; i++)
            if (f.options[i].value === value) return value
        return f.default
    }
    if (f.type === "text") {
        var s = typeof value === "string" ? value : String(f.default === undefined ? "" : f.default)
        return f.maxLength > 0 ? s.slice(0, f.maxLength) : s
    }
    return value
}

function defaults(schema) {
    var out = {}
    for (var i = 0; schema && i < schema.length; i++) out[schema[i].key] = schema[i].default
    return out
}

// Returns a copy of `settings` with every schema field validated.
function coerce(schema, settings) {
    var out = {}
    var src = settings && typeof settings === "object" ? settings : {}
    for (var k in src) out[k] = src[k]
    for (var i = 0; schema && i < schema.length; i++) {
        var f = schema[i]
        if (src[f.key] !== undefined) out[f.key] = coerceValue(f, src[f.key])
    }
    return out
}

function valueOf(schema, settings, key) {
    var f = field(schema, key)
    if (!f) return undefined
    var v = settings ? settings[key] : undefined
    return v === undefined ? f.default : coerceValue(f, v)
}

// `when` is { key: value or [values] } (all keys must match), or a list of such
// objects of which any one may match.
function shown(schema, settings, f) {
    if (!f.when) return true
    return [].concat(f.when).some(function(rule) {
        for (var key in rule)
            if ([].concat(rule[key]).indexOf(valueOf(schema, settings, key)) < 0) return false
        return true
    })
}

if (typeof module !== "undefined") module.exports = {
    shown: shown, COLORS: COLORS, field: field, coerceValue: coerceValue, defaults: defaults, coerce: coerce, valueOf: valueOf
}
