pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// Scans the shell's Wallpapers folder, remembers the current wallpaper per
// monitor, and applies new ones through wp-picker. Subfolders are colour
// names; a colour swatch filters the list to that subfolder.
Singleton {
    id: root

    readonly property string home: Quickshell.env("HOME") || ""
    readonly property string folder: Quickshell.shellPath("Wallpapers")

    // Folder names under Wallpapers/. The first entry clears the filter.
    readonly property var colors: [
        { name: "", label: "All", color: "transparent" },
        { name: "red", label: "Red", color: "#f87171" },
        { name: "orange", label: "Orange", color: "#fb923c" },
        { name: "yellow", label: "Yellow", color: "#facc15" },
        { name: "green", label: "Green", color: "#4ade80" },
        { name: "blue", label: "Blue", color: "#60a5fa" },
        { name: "purple", label: "Purple", color: "#c084fc" },
        { name: "pink", label: "Pink", color: "#f472b6" },
        { name: "neutral", label: "Neutral", color: "#a1a1aa" }
    ]

    property string colorFilter: ""
    property string search: ""

    property var allFiles: []

    // Starred wallpapers, kept across restarts.
    readonly property var favorites: favFile.adapter.paths || []
    property bool favoritesOnly: false
    function isFavorite(path) { return root.favorites.indexOf(path) >= 0 }
    function toggleFavorite(path) {
        var next = root.favorites.slice()
        var i = next.indexOf(path)
        if (i >= 0) next.splice(i, 1)
        else next.push(path)
        favFile.adapter.paths = next
        favFile.writeAdapter()
    }

    FileView {
        id: favFile
        path: Quickshell.statePath("wallpaper-favorites.json")
        printErrors: false
        adapter: JsonAdapter { property var paths: [] }
    }
    readonly property var files: {
        var prefix = root.colorFilter ? root.folder + "/" + root.colorFilter + "/" : ""
        var needle = root.search.trim().toLowerCase()
        var favs = root.favoritesOnly ? root.favorites : null
        return root.allFiles.filter(function(path) {
            if (favs && favs.indexOf(path) < 0) return false
            if (prefix && path.indexOf(prefix) !== 0) return false
            // Match against the path inside Wallpapers/, not the full path, so a
            // search like "home" or a username doesn't match every file.
            if (needle && path.slice(root.folder.length + 1).toLowerCase().indexOf(needle) < 0) return false
            return true
        })
    }

    function setColor(name) {
        root.colorFilter = root.colorFilter === name ? "" : name
    }
    function clearColor() { root.colorFilter = "" }
    function setSearch(text) { root.search = text || "" }
    function refresh() { scanner.restart() }

    function parse(text) {
        var out = []
        var lines = text.split("\n")
        for (var i = 0; i < lines.length; i++) {
            var name = lines[i].trim()
            if (!name) continue
            var lower = name.toLowerCase()
            if (/\.(jpg|jpeg|png|webp|bmp|gif|mp4|mkv|webm|mov|avi)$/.test(lower))
                out.push(root.folder + "/" + name)
        }
        out.sort(function(a, b) { return a.localeCompare(b) })
        root.allFiles = out
    }

    // What wp-picker last applied. "" is the entry for every screen.
    function currentFor(monitor) {
        var w = wpState.adapter.wallpapers || {}
        return w[monitor] || w[""] || ""
    }

    // Where the last pick was made: {monitor, path, x, y, w, h, at}.
    property var origin: null

    // card: the clicked item, if there is one, so the wallpaper can fly out of it.
    function setWallpaper(monitor, path, card) {
        if (!monitor || !path) return
        if (card) {
            var r = card.mapToItem(null, 0, 0, card.width, card.height)
            root.origin = { monitor: monitor, path: path, at: Date.now() / 1000,
                            x: r.x, y: r.y, w: r.width, h: r.height }
        }
        setter.exec(["wp-picker", "--set", path, "--monitor", monitor])
    }

    function next(monitor, step) {
        if (!root.files.length) return
        var cur = root.currentFor(monitor)
        var index = root.files.indexOf(cur)
        index = (index + (step || 1)) % root.files.length
        if (index < 0) index = root.files.length - 1
        root.setWallpaper(monitor, root.files[index])
    }

    FileView {
        id: wpState
        path: root.home + "/.config/wp-picker/state.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoadFailed: function(error) {
            if (error !== FileViewError.FileNotFound)
                console.warn("monarch-shell: wp-picker state read failed:", error)
        }
        adapter: JsonAdapter {
            property var wallpapers: ({})
            property var origin: null
            onOriginChanged: if (origin) root.origin = origin
            onWallpapersChanged: root.takeOver()
        }
    }

    // Tells wp-picker that the shell draws the wallpaper, so it starts no daemon.
    Component.onCompleted: Quickshell.execDetached(["sh", "-c",
        'echo "$1" > "$XDG_RUNTIME_DIR/monarch-shell.wallpaper"', "sh", String(Quickshell.processId)])

    // Other wallpaper daemons would cover the shell's layer. Login autostarts
    // can launch one after the shell, so check a few more times. Nothing is
    // stopped until there is a wallpaper to show in its place.
    function takeOver() {
        if (!Object.keys(wpState.adapter.wallpapers || {}).length) return
        stopDaemons()
        retry.tries = 0
        retry.restart()
    }
    function stopDaemons() {
        if (!killer.running) killer.running = true
    }

    Process {
        id: killer
        command: ["sh", "-c",
            "systemctl --user stop hyprpaper.service 2>/dev/null; "
            + "pkill -x 'mpvpaper|mpvpaper-holder|hyprpaper|swaybg|swww-daemon|awww-daemon'; true"]
    }

    Timer {
        id: retry
        property int tries: 0
        interval: 4000
        repeat: true
        onTriggered: {
            root.stopDaemons()
            if (++tries >= 4) stop()
        }
    }

    Process {
        id: scanner
        command: ["find", root.folder, "-type", "f", "-printf", "%P\n"]
        running: true
        stdout: StdioCollector { onStreamFinished: root.parse(text) }
        onExited: function(code) {
            if (code > 1) console.warn("monarch-shell: wallpaper scan failed", code)
        }
    }

    Process {
        id: setter
        onExited: function(code) {
            if (code !== 0) console.warn("monarch-shell: wp-picker exited with code", code)
        }
    }

    IpcHandler {
        target: "wallpapers"
        function refresh() { root.refresh() }
        function color(name: string) { root.setColor(name) }
        function search(text: string) { root.setSearch(text) }
    }
}
