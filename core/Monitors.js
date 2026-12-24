.pragma library

// Pure multi-monitor helpers. Layouts are saved per monitor *name*; when a
// monitor is unplugged or renamed its widgets would otherwise have no window.
// These functions decide, at runtime only, where such widgets are shown. The
// saved layout is never rewritten, so replugging the monitor restores it.

function names(screens) {
    var out = []
    for (var i = 0; i < (screens || []).length; i++) if (screens[i] && screens[i].name) out.push(screens[i].name)
    return out
}

// Instances whose saved monitor is not connected.
function orphans(instances, connected) {
    var out = []
    for (var i = 0; i < (instances || []).length; i++)
        if (connected.indexOf(instances[i].screen) < 0) out.push(instances[i])
    return out
}

// Instances to show on `screenName`: its own, plus every orphan when it is the
// primary (first) monitor. With no monitors connected nothing is shown.
function visibleFor(instances, screenName, connected) {
    if (!connected || connected.length === 0) return []
    var isPrimary = connected[0] === screenName
    var out = []
    for (var i = 0; i < (instances || []).length; i++) {
        var s = instances[i].screen
        if (s === screenName || (isPrimary && connected.indexOf(s) < 0)) out.push(instances[i])
    }
    return out
}

// Pixels of an off-screen-capable widget that always stay visible, so it can
// still be grabbed in edit mode.
var KEEP = 24

// Allowed range for a widget's start edge on one axis, in pixels.
function range(size, screen, offscreen) {
    return offscreen ? { lo: Math.min(0, KEEP - size), hi: Math.max(0, screen - KEEP) }
                     : { lo: 0, hi: Math.max(0, screen - size) }
}

// Keep a widget on screen (or, with `offscreen`, at least partly on it). x, y are fractions of the screen size, w, h
// are pixels (as stored). Returns fractions; widgets larger than the screen
// are pinned to the top-left corner.
function clampPosition(x, y, w, h, screenW, screenH, offscreen) {
    if (!(screenW > 0) || !(screenH > 0)) return { x: 0, y: 0 }
    var rx = range(w, screenW, offscreen), ry = range(h, screenH, offscreen)
    var cx = isFinite(x) ? x : 0, cy = isFinite(y) ? y : 0
    return { x: Math.min(rx.hi / screenW, Math.max(rx.lo / screenW, cx)),
             y: Math.min(ry.hi / screenH, Math.max(ry.lo / screenH, cy)) }
}

if (typeof module !== "undefined") module.exports = {
    names: names, orphans: orphans, visibleFor: visibleFor, KEEP: KEEP, range: range, clampPosition: clampPosition
}
