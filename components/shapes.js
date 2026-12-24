.pragma library

// Every shape is a list of radii around the centre. Because all lists have the
// same length, any shape can morph into any other by blending the numbers.
var POINTS = 144

function scallop(bumps, depth) {
    return a => 1 - depth + depth * Math.cos(bumps * a)
}

// Pointed bumps; sharpness above 1 narrows the tips.
function spikes(count, depth, sharpness) {
    return a => {
        var wave = Math.abs(((a * count / (2 * Math.PI)) % 1) * 2 - 1)
        return 1 - depth + depth * Math.pow(wave, sharpness)
    }
}

function polygon(sides, round) {
    var step = 2 * Math.PI / sides
    var inner = Math.cos(Math.PI / sides)
    return a => {
        var edge = inner / Math.cos((a % step) - step / 2)
        return edge * (1 - round) + (1 + inner) / 2 * round
    }
}

var builders = {
    circle: a => 1,
    square: a => Math.pow(Math.pow(Math.abs(Math.cos(a)), 4)
        + Math.pow(Math.abs(Math.sin(a)), 4), -0.25),
    // Boxier than `square`: a rounded rectangle when stretched over a card.
    rounded: a => Math.pow(Math.pow(Math.abs(Math.cos(a)), 6)
        + Math.pow(Math.abs(Math.sin(a)), 6), -1 / 6),
    pentagon: polygon(5, 0.3),
    triangle: polygon(3, 0.35),
    clover: a => 0.66 + 0.34 * Math.pow(Math.abs(Math.sin(2 * a)), 0.6),
    oval: a => 1 / Math.sqrt(Math.pow(Math.cos(a - Math.PI / 4), 2)
        + Math.pow(Math.sin(a - Math.PI / 4) / 0.68, 2)),
    flower: scallop(6, 0.11),
    sunny: scallop(8, 0.09),
    cookie9: scallop(9, 0.065),
    cookie12: scallop(12, 0.045),
    // Used by the desktop Shape widget.
    cookie4: scallop(4, 0.11),
    cookie7: scallop(7, 0.06),
    clover8: a => 0.74 + 0.26 * Math.pow(Math.abs(Math.sin(4 * a)), 0.6),
    verySunny: spikes(8, 0.24, 1.4),
    softBurst: scallop(10, 0.11),
    burst: spikes(12, 0.28, 1)
}

var cache = {}

function radii(name) {
    if (!cache[name]) {
        var build = builders[name] || builders.circle
        var list = []
        for (var i = 0; i < POINTS; i++)
            list.push(build(i / POINTS * 2 * Math.PI))
        var biggest = Math.max.apply(null, list)
        cache[name] = list.map(r => r / biggest)
    }
    return cache[name]
}

function mix(from, to, t) {
    return from.map((r, i) => r + (to[i] - r) * t)
}

if (typeof module !== "undefined") module.exports = { radii: radii, mix: mix }
