pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// Clipboard history on top of cliphist + wl-clipboard. While history is
// enabled the shell keeps two `wl-paste --watch cliphist store` watchers
// running (text and images); the list, copy and delete go through cliphist.
//
// History is stored by cliphist in its own database, so anything copied
// (including passwords) lands there until it is deleted or wiped.
Singleton {
    id: root

    property bool available: false
    // [{ id, text, image }], newest first.
    property var items: []

    readonly property bool collecting: available && Settings.data.clipboardHistory

    function refresh() {
        if (available && !listProc.running) listProc.running = true
    }

    function _parse(text) {
        var out = []
        var lines = text.split("\n")
        for (var i = 0; i < lines.length && out.length < 200; i++) {
            var line = lines[i]
            var tab = line.indexOf("\t")
            if (tab <= 0) continue
            var id = line.slice(0, tab)
            if (!/^\d+$/.test(id)) continue
            var body = line.slice(tab + 1)
            var img = /^\[\[ binary data .* \]\]$/.test(body)
            out.push({
                id: id,
                text: img ? body.replace(/^\[\[ binary data\s*/, "").replace(/\s*\]\]$/, "") : body.trim(),
                image: img
            })
        }
        items = out
    }

    // Puts an entry back on the clipboard, ready to paste.
    function copy(id) {
        if (!/^\d+$/.test(String(id)) || copyProc.running) return
        copyProc.command = ["sh", "-c", "cliphist decode \"$1\" | wl-copy", "sh", String(id)]
        copyProc.running = true
    }

    function remove(id) {
        if (!/^\d+$/.test(String(id)) || deleteProc.running) return
        deleteProc.command = ["sh", "-c", "printf '%s\\t\\n' \"$1\" | cliphist delete", "sh", String(id)]
        deleteProc.running = true
    }

    function wipe() { if (!wipeProc.running) wipeProc.running = true }

    Process {
        id: probe
        command: ["sh", "-c", "command -v cliphist && command -v wl-paste && command -v wl-copy"]
        running: true
        onExited: function(code) {
            root.available = code === 0
            if (root.available) root.refresh()
        }
    }

    Process {
        id: watchText
        command: ["wl-paste", "--type", "text", "--watch", "cliphist", "store"]
        running: root.collecting
    }
    Process {
        id: watchImage
        command: ["wl-paste", "--type", "image", "--watch", "cliphist", "store"]
        running: root.collecting
    }

    Process {
        id: listProc
        command: ["cliphist", "list"]
        stdout: StdioCollector { onStreamFinished: root._parse(text) }
    }
    Process { id: copyProc }
    Process { id: deleteProc; onExited: root.refresh() }
    Process { id: wipeProc; command: ["cliphist", "wipe"]; onExited: root.refresh() }

    IpcHandler {
        target: "monarch-clipboard"
        // Opens quick access on the clipboard page.
        function show() { ShellState.showQuickPage("clipboard") }
        function wipe() { root.wipe() }
    }
}
