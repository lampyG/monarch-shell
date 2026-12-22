pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../core/HyprConfig.js" as HC

// Live Hyprland option access through `hyprctl getoption` / `hyprctl keyword`.
// Values are always read back from the compositor. A change is "live" only if
// the compositor answered "ok" AND the read-back matches; otherwise it is
// reported as failed. Overrides are persisted by Monarch in its own state
// file (never in the user's Hyprland config) and re-applied at shell start.
Singleton {
    id: root
    property bool missing: false
    property bool ready: false
    property var values: ({})        // key -> current compositor value
    property var overrides: ({})     // key -> value Monarch re-applies at start
    property var status: ({})        // key -> "" | error text
    property string lastError: ""
    property string mode: "eval"   // "eval" (Lua), falls back to "keyword"; writeSupported=false if neither works
    property bool writeSupported: true
    property var queued: null      // latest write requested while another was in flight
    property bool refreshQueued: false
    property string debug: ""
    property var pending: null     // { key, value } awaiting read-back verification   // false once hyprctl answers "unknown request"
    property string helpText: ""           // `hyprctl --help`, to see which commands this build offers
    property string probeError: ""   // first raw hyprctl complaint when no option could be read

    function refresh() {
        if (missing) return
        if (reader.running) refreshQueued = true; else reader.running = true
    }

    function cmdFor(key, v) {
        if (mode === "eval") { var l = HC.luaFor(key, v); return l ? ["hyprctl", "eval", l] : null }
        return ["hyprctl", "keyword", key, String(v)]
    }

    function apply(key, raw) {
        var r = HC.validate(key, raw)
        if (!r.ok) { setStatus(key, r.error); return false }
        if (!writeSupported) return false
        if (setter.running || pending) { queued = { key: key, raw: raw }; return true }
        setter.key = key; setter.value = r.value
        setter.command = cmdFor(key, r.value)
        setter.running = true
        return true
    }

    function reset(key) {
        var o = Object.assign({}, overrides)
        delete o[key]
        overrides = o
        persist()
        setStatus(key, "Removed from Monarch overrides. Reload Hyprland to restore your config value.")
    }

    function setStatus(key, msg) {
        var s = Object.assign({}, status); s[key] = msg; status = s
    }

    function persist() { store.setText(JSON.stringify(root.overrides, null, 2)) }

    Process {
        id: reader
        command: ["sh", "-c",
            "command -v hyprctl >/dev/null 2>&1 || { echo MISSING; exit 0; }; for k in " + HC.OPTIONS.map(function (o) { return o.key }).join(" ")
            + "; do printf '%s\\t' \"$k\"; hyprctl getoption \"$k\" -j 2>&1 | tr -d '\\n'; echo; done"]
        stdout: StdioCollector {
            onStreamFinished: {
                var v = {}, err = ""
                if (text.indexOf("MISSING") === 0) { root.missing = true; root.ready = true; return }
                root.missing = false
                text.split("\n").forEach(function (line) {
                    var t = line.indexOf("\t")
                    if (t < 0) return
                    var val = HC.parseOption(line.slice(t + 1))
                    if (val !== null) v[line.slice(0, t)] = val
                    else if (!err) err = line.slice(t + 1).trim().slice(0, 160)
                })
                root.probeError = Object.keys(v).length ? "" : err
                root.values = v
                root.verifyPending()
                root.ready = true
                if (root.refreshQueued) { root.refreshQueued = false; root.refresh() }
            }
        }
    }

    Process {
        id: setter
        property string key: ""
        property var value: 0
        stdout: StdioCollector {
            onStreamFinished: {
                var out = text.trim()
                if (out.indexOf("unknown request") >= 0) {
                    if (root.mode === "eval") { root.mode = "keyword"; root.apply(setter.key, setter.value) }
                    else { root.writeSupported = false; if (!help.running) help.running = true }
                    return
                }
                // Success is decided by reading the value back, not by trusting the reply.
                root.debug = "mode=" + root.mode + " cmd=" + setter.command.slice(0, 3).join(" ") + "\nreply=" + (out || "(empty)")
                root.pending = { key: setter.key, value: setter.value, out: out }
                if (!errs.running) errs.running = true
                root.refresh()
            }
        }
    }

    // Called after a refresh: confirm or reject the pending write.
    function verifyPending() {
        if (!pending) return
        var p = pending; pending = null
        var got = values[p.key]
        if (got !== undefined && Math.abs(Number(got) - Number(p.value)) < 0.001) {
            var o = Object.assign({}, overrides); o[p.key] = p.value
            overrides = o; persist(); setStatus(p.key, "")
        } else {
            setStatus(p.key, "Not applied (" + mode + "). Hyprland said: " + (p.out || "(nothing)"))
        }
        if (queued) { var q = queued; queued = null; apply(q.key, q.raw) }
    }

    Process {
        id: errs
        command: ["hyprctl", "configerrors"]
        stdout: StdioCollector { onStreamFinished: root.debug += "\nconfigerrors=" + (text.trim() || "(none)").slice(0, 300) }
    }

    Process {
        id: help
        command: ["sh", "-c", "hyprctl --help 2>&1 | head -40"]
        stdout: StdioCollector { onStreamFinished: root.helpText = text.trim() }
    }

    // Re-apply saved overrides once at start (one process, not one per key).
    Process {
        id: replay
        stdout: StdioCollector { onStreamFinished: root.refresh() }
    }

    FileView {
        id: store
        path: Quickshell.statePath("monarch-shell/hypr-overrides.json")
        atomicWrites: true
        printErrors: false
        onLoaded: {
            try { root.overrides = HC.sanitizeOverrides(JSON.parse(store.text())) } catch (e) { root.overrides = ({}) }
            var cmds = []
            for (var k in root.overrides) { var l = HC.luaFor(k, root.overrides[k]); if (l) cmds.push("hyprctl eval '" + l + "'") }
            if (cmds.length && !root.missing) { replay.command = ["sh", "-c", cmds.join("; ")]; replay.running = true }
        }
    }

    Timer { interval: 1000; running: true; onTriggered: root.refresh() }
}
