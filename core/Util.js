.pragma library

// Shared helpers for the core singletons. Import with:
//   import "Util.js" as Util       (from core/)
//   import "../core/Util.js" as Util (from other dirs)

function clone(value) {
    return JSON.parse(JSON.stringify(value))
}

// With three arguments: plain numeric clamp. With four: validate first and
// fall back when the value is not a finite number (so a legitimate 0 is kept).
function clamp(value, min, max, fallback) {
    if (arguments.length < 4) return Math.max(min, Math.min(max, value))
    var n = Number(value)
    return isFinite(n) ? Math.max(min, Math.min(max, n)) : fallback
}

function num(value, fallback) {
    var n = Number(value)
    return isFinite(n) ? n : fallback
}

// JsonAdapter exposes JSON arrays as QML sequences, where Array.isArray() is
// false. Detect them by length instead.
function isList(value) {
    return value && typeof value.length === "number"
}
