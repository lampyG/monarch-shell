.pragma library

// Single source for popup motion vocabulary, shared by Motion (semantics),
// Settings (validation), PopupConfig (registry) and PopupInspector (UI).
var curves = [
    { key: "default",   label: "Per popup",  spring: true },
    { key: "jelly",     label: "Jelly",      spring: true },
    { key: "soft",      label: "Soft",       spring: true },
    { key: "snappy",    label: "Snappy",     spring: true },
    { key: "fast",      label: "Fast",       spring: true },
    { key: "smooth",    label: "Smooth",     spring: false },
    { key: "easeInOut", label: "Ease in-out", spring: false },
    { key: "overshoot", label: "Overshoot",  spring: false },
    { key: "bounce",    label: "Bounce",     spring: false },
    { key: "linear",    label: "Linear",     spring: false }
]

var feels = [
    { key: "jelly", label: "Jelly" },
    { key: "soft", label: "Soft" },
    { key: "snappy", label: "Snappy" },
    { key: "fast", label: "Fast" }
]

function curveKeys() {
    var out = []
    for (var i = 0; i < curves.length; i++) out.push(curves[i].key)
    return out
}

function feelKeys() {
    var out = []
    for (var i = 0; i < feels.length; i++) out.push(feels[i].key)
    return out
}
