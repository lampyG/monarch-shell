pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core
import "../core/Profiles.js" as Profiles
import "../core/Pfp.js" as Pfp

// Theme presets, workspace profiles and profile pictures. Profiles are only
// ever applied on request (no automatic switching). Stored in Monarch's own
// state directory; the active picture is mirrored atomically to ~/.face/pfp.png
// so the lock screen and dashboard pick it up directly.
Singleton {
    id: root
    property var profiles: []
    property string active: ""
    property string message: ""
    readonly property var presets: Profiles.PRESETS
    readonly property string exportPath: Quickshell.statePath("monarch-shell/profile-export.json")
    readonly property string importPath: Quickshell.statePath("monarch-shell/profile-import.json")

    readonly property string faceFile: (Quickshell.env("HOME") || "") + "/.face/pfp.png"
    readonly property string pfpDir: Quickshell.statePath("monarch-shell/pfp")
    readonly property string defaultPfpPath: Pfp.storedPath(root.pfpDir, "Default")
    property bool hasAvatar: false
    property int pfpVersion: 0
    readonly property string avatarSource: root.hasAvatar ? "file://" + root.faceFile + "?v=" + root.pfpVersion : ""

    property string pfpPendingTarget: ""
    property string pfpPendingPath: ""
    property string pfpPickerTarget: ""

    property bool startApplied: false
    function hypr(cmd, name) {
        Quickshell.execDetached(["sh", Quickshell.shellPath("tools/hypr-profile.sh"), cmd, name])
    }
    // Called from shell.qml so this singleton exists at startup.
    function init() {}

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

    function pfpFor(name) {
        if (!name || name === "Default") return Pfp.validPath(Settings.data.pfp)
        var p = Profiles.find(root.profiles, name)
        return p ? Pfp.validPath(p.pfp) : ""
    }

    function effectivePfp() {
        var p = Profiles.find(root.profiles, root.active)
        return (p && Pfp.validPath(p.pfp)) || Pfp.validPath(Settings.data.pfp)
    }

    function pfpTargetName(name) { return name && name !== "Default" ? name : "Default" }

    function choosePfp(name) {
        root.pfpPickerTarget = root.pfpTargetName(name)
        chooser.exec(["zenity", "--file-selection", "--title=Choose profile picture",
            '--file-filter=Images | *.png *.jpg *.jpeg *.webp *.bmp'])
    }

    function setPfp(name, path) {
        var src = Pfp.validPath(path)
        if (!src) { message = "Choose an image file (PNG, JPG, WebP or BMP)."; return }
        var target = root.pfpTargetName(name)
        root.pfpPendingTarget = target
        root.pfpPendingPath = Pfp.storedPath(root.pfpDir, target)
        setter.exec(["sh", "-c", Pfp.setScript(), "sh", src, root.pfpPendingPath, root.faceFile])
    }

    function removePfp(name) {
        var target = root.pfpTargetName(name)
        var stored = Pfp.storedPath(root.pfpDir, target)
        if (target === "Default") Settings.set("pfp", "")
        else {
            var list = root.profiles.map(function(p) {
                if (p.name !== target) return p
                var q = {}
                for (var k in p) q[k] = p[k]
                q.pfp = ""
                return q
            })
            root.profiles = list; persist()
        }
        remover.exec(["sh", "-c", Pfp.removeScript(), "sh", stored])
        root.syncAvatar()
        message = "Profile picture removed for " + target + "."
    }

    function refreshAvatar() {
        checker.exec(["test", "-f", root.faceFile])
    }

    function syncAvatar() {
        syncer.exec(["sh", "-c", Pfp.syncScript(), "sh", root.effectivePfp(), root.faceFile])
    }

    function applyPreset(key) {
        var p = Profiles.preset(key)
        if (!p || busy()) return
        applyTokens(p.tokens)
        active = ""
        root.syncAvatar()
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
        var existing = Profiles.find(root.profiles, n)
        var prof = Profiles.makeProfile(n, currentTokens(), withLayout ? DesktopWidgetState.layoutText() : "",
            wp, new Date().toISOString(), existing ? existing.pfp : "")
        var list = Profiles.upsert(root.profiles, prof)
        if (!list) { message = "Profile limit reached (" + Profiles.MAX_PROFILES + "). Delete one first."; return }
        root.profiles = list; root.active = n; persist()
        root.hypr("save", n)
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
        root.active = name; persist(); root.syncAvatar()
        root.hypr("apply", name)
        message = "Applied " + name + (notes.length ? " (" + notes.join("; ") + ")" : ".")
    }

    function remove(name) {
        root.profiles = Profiles.remove(root.profiles, name)
        if (root.active === name) root.active = ""
        root.hypr("remove", name)
        persist(); root.syncAvatar(); message = "Deleted " + name + "."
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

    // Adopt an existing ~/.face/pfp.png as the Default picture so it becomes
    // manageable from Profiles instead of only being changeable by file copy.
    Timer {
        interval: 200
        running: true
        onTriggered: {
            root.refreshAvatar()
            if (root.effectivePfp()) root.syncAvatar()
            else adopter.exec(["sh", "-c", Pfp.adoptScript(), "sh", root.faceFile, root.defaultPfpPath])
        }
    }

    Process {
        id: chooser
        stdout: StdioCollector {
            onStreamFinished: {
                var chosen = text.trim()
                if (chosen) root.setPfp(root.pfpPickerTarget, chosen)
            }
        }
    }

    Process {
        id: setter
        onExited: function(code) {
            if (code !== 0) { root.message = "Could not set profile picture."; return }
            var target = root.pfpPendingTarget, dst = root.pfpPendingPath
            if (target === "Default") Settings.set("pfp", dst)
            else {
                var list = root.profiles.map(function(p) {
                    if (p.name !== target) return p
                    var q = {}
                    for (var k in p) q[k] = p[k]
                    q.pfp = dst
                    return q
                })
                root.profiles = list; persist()
            }
            root.pfpPendingTarget = ""; root.pfpPendingPath = ""
            root.syncAvatar()
            root.message = "Profile picture set for " + target + "."
        }
    }

    Process { id: remover }

    Process {
        id: adopter
        onExited: function(code) {
            if (code === 0 && !Settings.data.pfp) Settings.set("pfp", root.defaultPfpPath)
        }
    }

    Process {
        id: syncer
        onExited: function(code) {
            if (code !== 0) console.warn("monarch-shell: could not sync profile picture")
            root.refreshAvatar()
        }
    }

    Process {
        id: checker
        onExited: function(code) {
            root.hasAvatar = code === 0
            root.pfpVersion++
        }
    }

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
        onLoaded: { var s = Profiles.parseStore(store.text()); root.profiles = s.profiles; root.active = s.active
            if (!root.startApplied && root.active) root.hypr("start", root.active)
            root.startApplied = true
        }
    }
}
