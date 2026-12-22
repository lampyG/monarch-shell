pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Wi-Fi networks through NetworkManager's nmcli: scan, connect, disconnect and
// forget. The radio switch and the current SSID stay in SystemService; this
// singleton only owns the network list and the actions on it.
//
// Passwords never appear in a process argument list: they are written to the
// stdin of `nmcli --ask`.
Singleton {
    id: root

    // [{ ssid, signal (0-100), security, secure, active, saved }], best first.
    property var networks: []
    property var savedNames: []
    property bool scanning: false
    // SSID with a connect, disconnect or forget in flight.
    property string busySsid: ""
    // Last result, for the page to show. `failedSsid` is the network it is about.
    property string message: ""
    property string failedSsid: ""
    property string ip: ""
    property string gateway: ""

    readonly property bool available: SystemService.wifiAvailable
    readonly property bool radioOn: SystemService.wifiOn
    readonly property string activeSsid: SystemService.wifiSsid

    property bool _rescan: true
    property string _stdin: ""
    property string _connectSsid: ""

    // nmcli -t escapes ':' and '\' inside fields with a backslash.
    function splitTerse(line) {
        var out = []
        var cur = ""
        for (var i = 0; i < line.length; i++) {
            var ch = line[i]
            if (ch === "\\" && i + 1 < line.length) { cur += line[i + 1]; i++ }
            else if (ch === ":") { out.push(cur); cur = "" }
            else cur += ch
        }
        out.push(cur)
        return out
    }

    function refresh(rescan) {
        if (!available || !radioOn) {
            networks = []
            ip = ""
            gateway = ""
            return
        }
        if (savedProc.running || listProc.running) return
        _rescan = rescan !== false
        scanning = true
        savedProc.running = true
    }

    function _parseSaved(text) {
        var names = []
        var lines = text.split("\n")
        for (var i = 0; i < lines.length; i++) {
            if (lines[i].trim() === "") continue
            var f = splitTerse(lines[i])
            if (f.length >= 2 && f[f.length - 1] === "802-11-wireless")
                names.push(f.slice(0, f.length - 1).join(":"))
        }
        savedNames = names
    }

    function _parseList(text) {
        var best = {}
        var lines = text.split("\n")
        for (var i = 0; i < lines.length; i++) {
            if (lines[i].trim() === "") continue
            var f = splitTerse(lines[i])
            if (f.length < 4) continue
            var ssid = f[1]
            if (ssid === "") continue          // hidden networks have no name to show
            var sig = parseInt(f[2])
            var sec = f[3] === "--" ? "" : f[3]
            var entry = {
                ssid: ssid,
                signal: isNaN(sig) ? 0 : sig,
                security: sec,
                secure: sec !== "",
                active: f[0] === "*",
                saved: savedNames.indexOf(ssid) >= 0
            }
            var old = best[ssid]
            if (!old || entry.active || (!old.active && entry.signal > old.signal))
                best[ssid] = entry
        }
        var list = []
        for (var k in best) list.push(best[k])
        list.sort(function (a, b) {
            if (a.active !== b.active) return a.active ? -1 : 1
            if (a.saved !== b.saved) return a.saved ? -1 : 1
            return b.signal - a.signal
        })
        networks = list
    }

    function _tidy(text) {
        var lines = String(text).split("\n")
        for (var i = lines.length - 1; i >= 0; i--) {
            var l = lines[i].trim()
            if (l !== "") return l.replace(/^Error:\s*/, "")
        }
        return ""
    }

    function _friendly(raw) {
        var lower = raw.toLowerCase()
        if (lower.indexOf("secrets were required") >= 0 || lower.indexOf("password") >= 0
            || lower.indexOf("(7)") >= 0)
            return "Wrong or missing password."
        if (lower.indexOf("no network with ssid") >= 0)
            return "That network is out of range."
        if (lower.indexOf("timeout") >= 0 || lower.indexOf("timed out") >= 0)
            return "The network did not answer in time."
        return raw !== "" ? raw : "Could not connect."
    }

    // password is optional; hidden connects to a network that does not broadcast.
    function connect(ssid, password, hidden) {
        if (!available || connectProc.running || actionProc.running) return
        message = ""
        failedSsid = ""
        busySsid = ssid
        _connectSsid = ssid
        var saved = savedNames.indexOf(ssid) >= 0
        var cmd
        if (password && password !== "") {
            cmd = ["nmcli", "--ask", "-w", "25", "device", "wifi", "connect", ssid]
            if (hidden) cmd = cmd.concat(["hidden", "yes"])
            _stdin = password + "\n"
        } else if (saved && !hidden) {
            cmd = ["nmcli", "-w", "25", "connection", "up", "id", ssid]
            _stdin = ""
        } else {
            cmd = ["nmcli", "-w", "25", "device", "wifi", "connect", ssid]
            if (hidden) cmd = cmd.concat(["hidden", "yes"])
            _stdin = ""
        }
        connectProc.command = cmd
        connectProc.running = true
    }

    function disconnect(ssid) { _action(["nmcli", "connection", "down", "id", ssid], ssid, "") }
    function forget(ssid) { _action(["nmcli", "connection", "delete", "id", ssid], ssid, "Forgot " + ssid + ".") }

    function _action(cmd, ssid, okMessage) {
        if (!available || connectProc.running || actionProc.running) return
        message = ""
        failedSsid = ""
        busySsid = ssid
        actionProc.okMessage = okMessage
        actionProc.command = cmd
        actionProc.running = true
    }

    Process {
        id: savedProc
        command: ["nmcli", "-t", "-f", "NAME,TYPE", "connection", "show"]
        stdout: StdioCollector { onStreamFinished: root._parseSaved(text) }
        // Run the list even if this failed, so the page never hangs on "scanning".
        onExited: listProc.running = true
    }

    Process {
        id: listProc
        command: ["nmcli", "-t", "-f", "IN-USE,SSID,SIGNAL,SECURITY", "device", "wifi", "list",
                  "--rescan", root._rescan ? "yes" : "no"]
        stdout: StdioCollector { onStreamFinished: root._parseList(text) }
        onExited: {
            root.scanning = false
            devProc.running = true
        }
    }

    // Current address, for the "connected" line.
    Process {
        id: devProc
        command: ["nmcli", "-g", "DEVICE,TYPE,STATE", "device"]
        stdout: StdioCollector {
            onStreamFinished: {
                var lines = text.split("\n")
                for (var i = 0; i < lines.length; i++) {
                    var f = root.splitTerse(lines[i])
                    if (f.length >= 3 && f[1] === "wifi" && f[2] === "connected") {
                        ipProc.command = ["nmcli", "-g", "IP4.ADDRESS,IP4.GATEWAY", "device", "show", f[0]]
                        ipProc.running = true
                        return
                    }
                }
                root.ip = ""
                root.gateway = ""
            }
        }
    }

    Process {
        id: ipProc
        stdout: StdioCollector {
            onStreamFinished: {
                var lines = text.split("\n")
                root.ip = lines.length > 0 ? lines[0].trim() : ""
                root.gateway = lines.length > 1 ? lines[1].trim() : ""
            }
        }
    }

    Process {
        id: connectProc
        stdinEnabled: true
        stdout: StdioCollector { id: connectOut }
        stderr: StdioCollector { id: connectErr }
        onStarted: {
            if (root._stdin !== "") {
                write(root._stdin)
                root._stdin = ""
            }
        }
        onExited: function(code) {
            var ssid = root._connectSsid
            root.busySsid = ""
            if (code === 0) {
                root.message = "Connected to " + ssid + "."
                root.failedSsid = ""
            } else {
                root.failedSsid = ssid
                root.message = root._friendly(root._tidy(connectErr.text !== "" ? connectErr.text : connectOut.text))
            }
            root.refresh(false)
        }
    }

    Process {
        id: actionProc
        property string okMessage: ""
        stderr: StdioCollector { id: actionErr }
        onExited: function(code) {
            root.busySsid = ""
            root.message = code === 0 ? okMessage : root._tidy(actionErr.text)
            root.refresh(false)
        }
    }

    // Reconnects and radio changes arrive through SystemService's nmcli
    // monitor; follow them so the list never shows a stale "connected".
    Connections {
        target: SystemService
        function onWifiSsidChanged() { if (!root.scanning && root.busySsid === "") root.refresh(false) }
        function onWifiOnChanged() { root.refresh(true) }
    }
}
