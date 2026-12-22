pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core
import "../core/Profiles.js" as Profiles

// Theme presets and workspace profiles. Profiles are only ever applied on
// request (no automatic switching). Stored in Monarch's own state directory.
Singleton {
    id: root
    property var profiles: []
    property string active: ""
    property string message: ""
    readonly property var presets: Profiles.PRESETS
    readonly property string exportPath: Quickshell.statePath("monarch-shell/profile-export.json")
    readonly property string importPath: Quickshell.statePath("monarch-shell/profile-import.json")

    function currentTokens() {
        var t = {}
        for (var k in Profiles.TOKENS) t[k] = Settings.data[k]
        return Profiles.sanitizeTokens(t)
    }

    function busy() {
        if (Settings.transacting || DesktopWidgetState.editMode) { message = "Finish editing in Monarch Studio first."; return true }
        return false
    }

    function applyTokens(tokens) {
        var t = Profiles.sanitizeTokens(tokens)
        for (var k in t) Settings.set(k, t[k])
    }

    function applyPreset(key) {
        var p = Profiles.preset(key)
        if (!p || busy()) return
        applyTokens(p.tokens)
        active = ""
        message = "Applied preset " + p.label + "."
    }

    function saveCurrent(name, withLayout, withWallpapers) {
        var n = Profiles.validName(name)
        if (!n) { message = "Enter a name (1-40 characters)."; return }
        var wp = {}
        if (withWallpapers)
            for (var i = 0; i < Quickshell.screens.length; i++) {
                var m = Quickshell.screens[i].name, path = WallpaperService.currentFor(m)
                if (path) wp[m] = path
            }
        var prof = Profiles.makeProfile(n, currentTokens(), withLayout ? DesktopWidgetState.layoutText() : "", wp, new Date().toISOString())
        var list = Profiles.upsert(root.profiles, prof)
        if (!list) { message = "Profile limit reached (" + Profiles.MAX_PROFILES + "). Delete one first."; return }
        root.profiles = list; root.active = n; persist()
        message = "Saved profile " + n + "."
    }

    function apply(name) {
        var p = Profiles.find(root.profiles, name)
        if (!p || busy()) return
        applyTokens(p.tokens)
        var notes = []
        if (p.layout) { var err = DesktopWidgetState.applyLayoutText(p.layout); if (err) notes.push("layout not applied: " + err) }
        for (var m in p.wallpapers) {
            var known = false
            for (var i = 0; i < Quickshell.screens.length; i++) if (Quickshell.screens[i].name === m) known = true
            if (known) WallpaperService.setWallpaper(m, p.wallpapers[m]); else notes.push("monitor " + m + " not connected")
        }
        root.active = name; persist()
        message = "Applied " + name + (notes.length ? " (" + notes.join("; ") + ")" : ".")
    }

    function remove(name) {
        root.profiles = Profiles.remove(root.profiles, name)
        if (root.active === name) root.active = ""
        persist(); message = "Deleted " + name + "."
    }

    function exportProfile(name) {
        var p = Profiles.find(root.profiles, name)
        if (!p) return
        Quickshell.execDetached(["sh", "-c", 'umask 077; mkdir -p "$(dirname "$2")" && printf %s "$1" > "$2"',
            "sh", Profiles.serializeProfile(p), exportPath])
        message = "Exported to " + exportPath
    }

    function importFromFile() { reader.running = true }

    function importText(text) {
        var r = Profiles.parseProfile(text)
        if (!r.ok) { message = "Import failed: " + r.error; return }
        var p = r.profile
        p.name = Profiles.uniqueName(root.profiles, p.name)
        var list = Profiles.upsert(root.profiles, p)
        if (!list) { message = "Profile limit reached."; return }
        root.profiles = list; persist()
        message = "Imported " + p.name + (r.warnings.length ? ". " + r.warnings.join(" ") : ".")
    }

    function persist() { store.setText(Profiles.storeText(root.active, root.profiles)) }

    Process {
        id: reader
        command: ["cat", root.importPath]
        stdout: StdioCollector { onStreamFinished: root.importText(text) }
        stderr: StdioCollector { onStreamFinished: if (text.trim() !== "") root.message = "Import failed: cannot read " + root.importPath }
    }

    FileView {
        id: store
        path: Quickshell.statePath("monarch-shell/profiles.json")
        atomicWrites: true
        printErrors: false
        onLoaded: { var s = Profiles.parseStore(store.text()); root.profiles = s.profiles; root.active = s.active }
    }
}
