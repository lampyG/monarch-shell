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

// Keep a widget fully on screen. x, y are fractions of the screen size, w, h
// are pixels (as stored). Returns fractions; widgets larger than the screen
// are pinned to the top-left corner.
function clampPosition(x, y, w, h, screenW, screenH) {
    if (!(screenW > 0) || !(screenH > 0)) return { x: 0, y: 0 }
    var maxX = Math.max(0, 1 - w / screenW), maxY = Math.max(0, 1 - h / screenH)
    var cx = isFinite(x) ? x : 0, cy = isFinite(y) ? y : 0
    return { x: Math.min(maxX, Math.max(0, cx)), y: Math.min(maxY, Math.max(0, cy)) }
}

if (typeof module !== "undefined") module.exports = {
    names: names, orphans: orphans, visibleFor: visibleFor, clampPosition: clampPosition
}
