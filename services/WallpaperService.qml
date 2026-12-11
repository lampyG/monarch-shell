pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// A small in-shell daemon around `wp-picker`: scans the wallpaper folder,
// remembers the current wallpaper per monitor, and applies a new one.
Singleton {
    id: root
    property var files: []
    // Defaults to ~/Wallpapers; wp-picker's own state file overrides it.
    readonly property string home: Quickshell.env("HOME") || ""
    property string folder: root.home + "/Wallpapers"

    function refresh() { scanner.running = false; scanner.running = true }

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
        root.files = out
    }

    function currentFor(monitor) {
        var w = wpState.adapter.wallpapers
        return (w && w[monitor]) ? w[monitor] : ""
    }

    function setWallpaper(monitor, path) {
        if (!monitor || !path) return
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
        onLoaded: {
            var configured = wpState.adapter.folder
            if (configured && configured !== root.folder) {
                root.folder = configured
                root.refresh()
            }
        }
        onLoadFailed: function(error) {
            if (error !== FileViewError.FileNotFound)
                console.warn("monarch-shell: wp-picker state read failed:", error)
        }
        adapter: JsonAdapter {
            property string folder: ""
            property var wallpapers: ({})
        }
    }

    Process {
        id: scanner
        command: ["find", root.folder, "-maxdepth", "1", "-type", "f", "-printf", "%f\n"]
        running: true
        stdout: StdioCollector { onStreamFinished: root.parse(text) }
        onExited: function(code) {
            if (code !== 0) console.warn("monarch-shell: wallpaper scan failed", code)
        }
    }

    Process { id: setter }

    IpcHandler {
        target: "wallpapers"
        function refresh() { root.refresh() }
    }
}
