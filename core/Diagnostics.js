.pragma library

// Diagnostics probe: one shell script, one output format, parsed here.
// Output lines: "DEP <cmd> 1|0", "VER <name> <text>", "SHADER <file>",
// "NOQSB <file>", "ERR <text>".

// feature: what stops working without it. optional deps never break the shell.
var DEPS = [
    { cmd: "hyprctl",       feature: "Hyprland control, keyboard layout, config reload" },
    { cmd: "nmcli",         feature: "Wi-Fi status and toggle" },
    { cmd: "wl-copy",       feature: "Copying calculator results (wl-clipboard)" },
    { cmd: "wp-picker",     feature: "Setting wallpapers" },
    { cmd: "brightnessctl", feature: "Brightness control" },
    { cmd: "grim",          feature: "Screenshots" },
    { cmd: "slurp",         feature: "Region selection for recording" },
    { cmd: "wf-recorder",   feature: "Screen recording" },
    { cmd: "cava",          feature: "Audio visualizer" },
    { cmd: "matugen",       feature: "Wallpaper-based colours" },
    { cmd: "qsb",           feature: "Rebuilding shaders (only needed after editing .frag files)" }
]

// The script reads the shaders directory from $1 and never interpolates it.
function probeScript() {
    var names = DEPS.map(function (d) { return d.cmd }).join(" ")
    return "for c in " + names + "; do if command -v \"$c\" >/dev/null 2>&1; then echo \"DEP $c 1\"; else echo \"DEP $c 0\"; fi; done\n"
        + "echo \"VER quickshell $( (quickshell --version || qs --version) 2>&1 | head -1)\"\n"
        + "echo \"VER hyprland $(hyprctl version 2>&1 | head -1)\"\n"
        + "for f in \"$1\"/*.frag; do [ -e \"$f\" ] || continue; if [ -e \"$f.qsb\" ]; then echo \"SHADER $(basename \"$f\")\"; else echo \"NOQSB $(basename \"$f\")\"; fi; done\n"
        + "hyprctl configerrors 2>&1 | head -5 | sed 's/^/ERR /'\n"
}

function parseProbe(text) {
    var r = { deps: {}, versions: {}, shaders: [], missingShaders: [], configErrors: [] }
    String(text).split("\n").forEach(function (line) {
        var m
        if ((m = /^DEP (\S+) ([01])$/.exec(line))) r.deps[m[1]] = m[2] === "1"
        else if ((m = /^VER (\S+) (.*)$/.exec(line))) r.versions[m[1]] = /not found/i.test(m[2]) ? "not installed" : m[2].trim()
        else if ((m = /^SHADER (.+)$/.exec(line))) r.shaders.push(m[1])
        else if ((m = /^NOQSB (.+)$/.exec(line))) r.missingShaders.push(m[1])
        else if ((m = /^ERR (.*)$/.exec(line))) {
            var e = m[1].trim()
            // "no errors" style replies are not errors.
            if (e && !/^(no|none|0 )/i.test(e) && !/not found|command not found/i.test(e)) r.configErrors.push(e)
        }
    })
    return r
}

function missingDeps(deps) {
    return DEPS.filter(function (d) { return deps[d.cmd] === false })
}

// Plain-text report for copying into a bug report.
// info: { probe, qt, screens: [{name,width,height,scale}], services: [{name, ok, detail}] }
function formatReport(info) {
    var p = info.probe || parseProbe("")
    var L = ["Monarch Shell diagnostics"]
    L.push("Quickshell: " + (p.versions.quickshell || "unknown"))
    L.push("Qt: " + (info.qt || "unknown"))
    L.push("Hyprland: " + (p.versions.hyprland || "unknown"))
    L.push("", "Monitors:")
    ;(info.screens || []).forEach(function (s) { L.push("  " + s.name + " " + s.width + "x" + s.height + " @" + s.scale + "x") })
    L.push("", "Services:")
    ;(info.services || []).forEach(function (s) { L.push("  " + (s.ok ? "ok      " : "PROBLEM ") + s.name + (s.detail ? " - " + s.detail : "")) })
    if (info.contrast) {
        L.push("", "Contrast (WCAG):")
        info.contrast.forEach(function (c) { L.push("  " + (c.ok ? "ok      " : "LOW     ") + c.name + " " + c.ratio + ":1 (needs " + c.min + ")") })
    }
    L.push("", "Shaders: " + p.shaders.length + " baked" + (p.missingShaders.length ? ", missing .qsb: " + p.missingShaders.join(", ") : ""))
    var miss = missingDeps(p.deps)
    L.push("", "Missing optional tools:" + (miss.length ? "" : " none"))
    miss.forEach(function (d) { L.push("  " + d.cmd + " - " + d.feature) })
    L.push("", "Hyprland config errors:" + (p.configErrors.length ? "" : " none"))
    p.configErrors.forEach(function (e) { L.push("  " + e) })
    return L.join("\n")
}

if (typeof module !== "undefined") module.exports = {
    DEPS: DEPS, probeScript: probeScript, parseProbe: parseProbe, missingDeps: missingDeps, formatReport: formatReport
}
