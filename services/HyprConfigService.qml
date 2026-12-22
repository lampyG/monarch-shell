pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../core/HyprConfig.js" as HC

// Safe editing of the user's real Hyprland config files. Never regenerates
// content: the editor shows the actual file, saves only what the user typed,
// after (1) an external-modification check, (2) a timestamped backup and
// (3) a heuristic lint warning. Writes go through FileView (atomicWrites).
Singleton {
    id: root
    readonly property string dir: Quickshell.env("HOME") + "/.config/hypr"
    readonly property string backupDir: Quickshell.statePath("monarch-shell/hypr-backups")
    property var files: []
    property string current: ""
    property string text: ""            // text as loaded from disk
    property string loadedFp: ""
    property string message: ""
    property bool conflict: false
    property var backups: []

    function open(path) {
        if (!HC.isEditablePath(dir, path)) { message = "Not an editable Hyprland config path."; return }
        current = path; conflict = false; message = ""
        file.path = path
        file.reload()
        listBackups()
    }

    function refreshFiles() { lister.running = true }
    function listBackups() { bl.running = true }

    // Returns true when a save was started.
    function save(newText, force) {
        if (!current) return false
        if (!force && HC.externallyModified(loadedFp, file.text())) {
            conflict = true; message = "File changed on disk since you opened it. Reload, or save anyway."
            return false
        }
        var issues = HC.lintLua(newText)
        var warn = issues.length ? " (lint: line " + issues[0].line + " " + issues[0].message + ")" : ""
        backup.command = ["sh", "-c", "mkdir -p '" + backupDir + "' && cp -p '" + current + "' '"
            + backupDir + "/" + HC.backupName(current, Date.now()) + "'"]
        pendingText = newText; pendingWarn = warn
        backup.running = true
        return true
    }
    property string pendingText: ""
    property string pendingWarn: ""

    function reloadHyprland() { reloadProc.running = true }

    function restore(backupName) {
        if (!current || backupName.indexOf("/") >= 0) return
        restoreProc.command = ["cp", "-p", backupDir + "/" + backupName, current]
        restoreProc.running = true
    }

    Process {
        id: backup
        onExited: function (code) {
            if (code !== 0) { root.message = "Backup failed; file NOT saved."; return }
            file.setText(root.pendingText)
            root.message = "Saved with backup." + root.pendingWarn + " Reload Hyprland to apply."
            root.conflict = false
            file.reload(); root.listBackups()
        }
    }
    Process { id: reloadProc; command: ["hyprctl", "reload"]
        stdout: StdioCollector { onStreamFinished: root.message = text.trim() === "ok" ? "Hyprland reloaded." : "Reload: " + text.trim() }
        onExited: function (c) { if (c === 127) root.message = "hyprctl is not installed." } }
    Process { id: restoreProc; onExited: function (c) { root.message = c === 0 ? "Restored backup. Reload Hyprland to apply." : "Restore failed."; file.reload() } }
    Process {
        id: lister
        command: ["sh", "-c", "ls -1 '" + root.dir + "' 2>/dev/null"]
        stdout: StdioCollector { onStreamFinished: root.files = text.split("\n").filter(function (n) { return /\.(lua|conf)$/.test(n) }).map(function (n) { return root.dir + "/" + n }) }
    }
    Process {
        id: bl
        command: ["sh", "-c", "ls -1t '" + root.backupDir + "' 2>/dev/null | grep '^" + (root.current.split("/").pop()) + "\\.' | head -20"]
        stdout: StdioCollector { onStreamFinished: root.backups = text.split("\n").filter(function (n) { return n }) }
    }
    FileView {
        id: file
        atomicWrites: true
        printErrors: false
        onLoaded: { root.text = file.text(); root.loadedFp = HC.fingerprint(root.text); root.conflict = false }
        onLoadFailed: root.message = "Could not read file."
    }
    Component.onCompleted: refreshFiles()
}
