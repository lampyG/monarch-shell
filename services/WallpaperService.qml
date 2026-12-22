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
    readonly property var files: {
        var prefix = root.colorFilter ? root.folder + "/" + root.colorFilter + "/" : ""
        var needle = root.search.trim().toLowerCase()
        return root.allFiles.filter(function(path) {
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

    function currentFor(monitor) {
        if (AsciiService.enabled) {
            var picked = AsciiService.picks()[monitor]
            if (picked) return picked
        }
        return savedFor(monitor)
    }

    // What wp-picker last applied.
    function savedFor(monitor) {
        var w = wpState.adapter.wallpapers
        return (w && w[monitor]) ? w[monitor] : ""
    }

    function setWallpaper(monitor, path) {
        if (!monitor || !path) return
        // wp-picker would start a wallpaper daemon again, so skip it here.
        if (AsciiService.enabled) { AsciiService.pick(monitor, path); return }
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
