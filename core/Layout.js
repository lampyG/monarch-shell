.pragma library

// Pure geometry for the desktop widget editor: snapping, alignment guides and
// resizing from any handle. No QML types here so it can be unit tested with
// node (tests/layout.test.js). All values are pixels in screen space.

function round(v) { return Math.round(v) }

function gridSnap(v, grid) {
    return grid > 0 ? Math.round(v / grid) * grid : v
}

// Candidate lines on one axis: screen edges/centre plus every other widget's
// start, centre and end. `inset` keeps widgets clear of the shell frame.
function axisTargets(others, screenSize, axis, inset) {
    var t = [
        { pos: inset, kind: "edge" },
        { pos: screenSize / 2, kind: "centre" },
        { pos: screenSize - inset, kind: "edge" }
    ]
    for (var i = 0; i < others.length; i++) {
        var o = others[i]
        var start = axis === "x" ? o.x : o.y
        var len = axis === "x" ? o.w : o.h
        t.push({ pos: start, kind: "widget", ref: o, start: o.y, end: o.y + o.h })
        t.push({ pos: start + len / 2, kind: "widget", ref: o })
        t.push({ pos: start + len, kind: "widget", ref: o })
        if (axis === "y") {
            t[t.length - 3].start = o.x; t[t.length - 3].end = o.x + o.w
            t[t.length - 2].start = o.x; t[t.length - 2].end = o.x + o.w
            t[t.length - 1].start = o.x; t[t.length - 1].end = o.x + o.w
        } else {
            t[t.length - 3].start = o.y; t[t.length - 3].end = o.y + o.h
            t[t.length - 2].start = o.y; t[t.length - 2].end = o.y + o.h
            t[t.length - 1].start = o.y; t[t.length - 1].end = o.y + o.h
        }
    }
    return t
}

// Best snap for a set of moving features (e.g. left, centre, right edges).
// Returns { delta, target } or null when nothing is within `threshold`.
function bestSnap(features, targets, threshold) {
    var best = null
    for (var i = 0; i < features.length; i++) {
        for (var j = 0; j < targets.length; j++) {
            var d = targets[j].pos - features[i]
            if (Math.abs(d) <= threshold && (!best || Math.abs(d) < Math.abs(best.delta)))
                best = { delta: d, target: targets[j] }
        }
    }
    return best
}

function guideFor(orient, pos, rect, target) {
    var from, to
    if (orient === "v") { from = rect.y; to = rect.y + rect.h }
    else { from = rect.x; to = rect.x + rect.w }
    if (target.start !== undefined) {
        from = Math.min(from, target.start)
        to = Math.max(to, target.end)
    }
    return { orient: orient, pos: pos, from: from, to: to }
}

// Move a rect. Snaps to other widgets / screen lines first; falls back to the
// grid on an axis that found no alignment. Result is kept on screen, unless
// opts.keep is set: then only that many pixels must stay visible.
// opts: { grid, threshold, inset, snapToOthers, keep }
function snapMove(rect, others, screen, opts) {
    opts = opts || {}
    var grid = opts.grid === undefined ? 8 : opts.grid
    var th = opts.threshold === undefined ? 6 : opts.threshold
    var inset = opts.inset || 0
    var use = opts.snapToOthers !== false
    var x = rect.x, y = rect.y
    var guides = []

    if (use) {
        var sx = bestSnap([x, x + rect.w / 2, x + rect.w],
            axisTargets(others, screen.w, "x", inset), th)
        var sy = bestSnap([y, y + rect.h / 2, y + rect.h],
            axisTargets(others, screen.h, "y", inset), th)
        if (sx) x += sx.delta
        if (sy) y += sy.delta
        if (sx) guides.push(guideFor("v", sx.target.pos, { x: x, y: y, w: rect.w, h: rect.h }, sx.target))
        if (sy) guides.push(guideFor("h", sy.target.pos, { x: x, y: y, w: rect.w, h: rect.h }, sy.target))
        if (!sx) x = gridSnap(x, grid)
        if (!sy) y = gridSnap(y, grid)
    } else {
        x = gridSnap(x, grid)
        y = gridSnap(y, grid)
    }

    if (opts.keep > 0) {
        x = Math.max(opts.keep - rect.w, Math.min(screen.w - opts.keep, x))
        y = Math.max(opts.keep - rect.h, Math.min(screen.h - opts.keep, y))
    } else {
        x = Math.max(0, Math.min(screen.w - rect.w, x))
        y = Math.max(0, Math.min(screen.h - rect.h, y))
    }
    return { x: round(x), y: round(y), guides: guides }
}

// Resize from one of: n s e w ne nw se sw. `start` is the rect when the drag
// began; dx/dy the pointer travel. limits: {minW,maxW,minH,maxH}. Opposite
// edge stays fixed. opts: { grid, threshold, inset, snapToOthers, keepAspect }
function resizeRect(handle, start, dx, dy, limits, others, screen, opts) {
    opts = opts || {}
    var grid = opts.grid === undefined ? 8 : opts.grid
    var th = opts.threshold === undefined ? 6 : opts.threshold
    var inset = opts.inset || 0
    var use = opts.snapToOthers !== false
    var guides = []

    var left = start.x, top = start.y
    var right = start.x + start.w, bottom = start.y + start.h
    var movesW = handle.indexOf("w") >= 0
    var movesE = handle.indexOf("e") >= 0
    var movesN = handle.indexOf("n") >= 0
    var movesS = handle.indexOf("s") >= 0

    if (movesW) left += dx
    if (movesE) right += dx
    if (movesN) top += dy
    if (movesS) bottom += dy

    function snapEdge(value, axis) {
        if (use) {
            var s = bestSnap([value],
                axisTargets(others, axis === "x" ? screen.w : screen.h, axis, inset), th)
            if (s) return { v: value + s.delta, target: s.target }
        }
        return { v: gridSnap(value, grid), target: null }
    }

    var s
    if (movesW) { s = snapEdge(left, "x"); left = s.v; if (s.target) guides.push({ axis: "x", t: s.target, v: left }) }
    if (movesE) { s = snapEdge(right, "x"); right = s.v; if (s.target) guides.push({ axis: "x", t: s.target, v: right }) }
    if (movesN) { s = snapEdge(top, "y"); top = s.v; if (s.target) guides.push({ axis: "y", t: s.target, v: top }) }
    if (movesS) { s = snapEdge(bottom, "y"); bottom = s.v; if (s.target) guides.push({ axis: "y", t: s.target, v: bottom }) }

    // Size limits, anchored to the edge that is not moving.
    var free = opts.keep > 0
    var maxW = free ? limits.maxW : Math.min(limits.maxW, screen.w)
    var maxH = free ? limits.maxH : Math.min(limits.maxH, screen.h)
    var w = Math.max(limits.minW, Math.min(maxW, right - left))
    var h = Math.max(limits.minH, Math.min(maxH, bottom - top))

    if (opts.keepAspect && start.h > 0) {
        var ratio = start.w / start.h
        if (movesE || movesW) h = Math.max(limits.minH, Math.min(maxH, w / ratio))
        else w = Math.max(limits.minW, Math.min(maxW, h * ratio))
    }

    var x = movesW ? right - w : left
    var y = movesN ? bottom - h : top
    if (!movesW && !movesE) x = start.x
    if (!movesN && !movesS) y = start.y

    // Keep inside the screen by shifting, then trimming if still too large.
    if (!free) {
        if (x < 0) { if (movesW) w = Math.max(limits.minW, w + x); x = 0 }
        if (y < 0) { if (movesN) h = Math.max(limits.minH, h + y); y = 0 }
        if (x + w > screen.w) { if (movesE || !movesW) w = Math.max(limits.minW, screen.w - x); else x = screen.w - w }
        if (y + h > screen.h) { if (movesS || !movesN) h = Math.max(limits.minH, screen.h - y); else y = screen.h - h }
    }

    var rect = { x: round(x), y: round(y), w: round(w), h: round(h) }
    var out = []
    for (var i = 0; i < guides.length; i++) {
        var g = guides[i]
        out.push(guideFor(g.axis === "x" ? "v" : "h", g.v, rect, g.t))
    }
    return { x: rect.x, y: rect.y, w: rect.w, h: rect.h, guides: out }
}

if (typeof module !== "undefined") module.exports = {
    gridSnap: gridSnap, snapMove: snapMove, resizeRect: resizeRect,
    bestSnap: bestSnap
}
