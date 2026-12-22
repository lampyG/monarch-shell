.pragma library

// Pure helpers for the workspace overview (no Quickshell needed; see tests/).

// Smallest positive workspace id that does not exist yet.
function nextFreeId(ids) {
    var used = {}
    ids.forEach(function (i) { used[i] = true })
    var n = 1
    while (used[n]) n++
    return n
}

// Columns that fit in `avail` px for cards of width `card` with `gap` between.
function columns(avail, card, gap, count) {
    var c = Math.floor((avail + gap) / (card + gap))
    return Math.max(1, Math.min(c, Math.max(1, count)))
}

// Window rect as fractions (0..1) of its monitor, clamped so partly offscreen
// windows still show inside the preview. `mon` = {x, y, w, h} in logical px.
function fraction(at, size, mon) {
    if (!at || !size || !mon || mon.w <= 0 || mon.h <= 0) return null
    var x0 = Math.max(0, (at[0] - mon.x) / mon.w), y0 = Math.max(0, (at[1] - mon.y) / mon.h)
    var x1 = Math.min(1, (at[0] - mon.x + size[0]) / mon.w), y1 = Math.min(1, (at[1] - mon.y + size[1]) / mon.h)
    if (x1 <= x0 || y1 <= y0) return null
    return { x: x0, y: y0, w: x1 - x0, h: y1 - y0 }
}

// Logical monitor size from a `hyprctl monitors` entry (scale and rotation aware).
function logicalSize(m) {
    if (!m || !m.width || !m.height) return null
    var s = m.scale > 0 ? m.scale : 1
    var rot = (m.transform | 0) % 2 === 1
    return { x: m.x | 0, y: m.y | 0, w: (rot ? m.height : m.width) / s, h: (rot ? m.width : m.height) / s }
}

// Next index in a list of `n` items, wrapping. dir = +1 / -1.
function step(i, dir, n) {
    if (n <= 0) return -1
    if (i < 0) return dir > 0 ? 0 : n - 1
    return (i + dir + n) % n
}

// Grid move that stays inside the list (no wrap): returns the same index at an edge.
function grid(i, dx, dy, cols, n) {
    if (n <= 0) return -1
    if (i < 0) return 0
    var r = Math.floor(i / cols), c = i % cols
    var nc = c + dx, nr = r + dy
    if (nc < 0 || nc >= cols || nr < 0) return i
    var j = nr * cols + nc
    return j < n ? j : i
}

if (typeof module !== "undefined") module.exports = {
    nextFreeId: nextFreeId, columns: columns, fraction: fraction, logicalSize: logicalSize, step: step, grid: grid
}
