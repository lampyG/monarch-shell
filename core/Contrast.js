.pragma library

// WCAG 2.x contrast helpers, used by Diagnostics to flag unreadable theme
// combinations. Colours are {r,g,b} in 0..1 (the shape of a QML `color`).

function lin(c) { return c <= 0.03928 ? c / 12.92 : Math.pow((c + 0.055) / 1.055, 2.4) }

function luminance(c) { return 0.2126 * lin(c.r) + 0.7152 * lin(c.g) + 0.0722 * lin(c.b) }

function ratio(a, b) {
    var la = luminance(a), lb = luminance(b)
    return (Math.max(la, lb) + 0.05) / (Math.min(la, lb) + 0.05)
}

// Flatten a translucent colour over an opaque backdrop.
function over(fg, bg) {
    var a = fg.a === undefined ? 1 : fg.a
    return { r: fg.r * a + bg.r * (1 - a), g: fg.g * a + bg.g * (1 - a), b: fg.b * a + bg.b * (1 - a) }
}

// level: "AA" body text 4.5, "large" / UI components 3.
function grade(r) { return r >= 7 ? "AAA" : r >= 4.5 ? "AA" : r >= 3 ? "AA large" : "fail" }

// pairs: [{ name, fg, bg, min }] -> [{ name, ratio, min, ok, grade }]
function audit(pairs) {
    return pairs.map(function (p) {
        var r = ratio(over(p.fg, p.bg), p.bg), min = p.min || 4.5
        return { name: p.name, ratio: Math.round(r * 100) / 100, min: min, ok: r >= min, grade: grade(r) }
    })
}

if (typeof module !== "undefined") module.exports = {
    luminance: luminance, ratio: ratio, over: over, grade: grade, audit: audit
}
