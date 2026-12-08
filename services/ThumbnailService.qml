pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Lazily extracts a still frame for video wallpapers so the scroller can show
// a thumbnail for every entry. One process at a time, cached under statePath.
Singleton {
    id: root
    property var done: []
    property var queue: []
    property bool busy: false
    property string current: ""
    property bool ready: false

    readonly property string cacheDir: Quickshell.cachePath("monarch-shell/thumbs")

    function nameFor(source) {
        var base = source.split("/").pop()
        var hash = 0
        for (var i = 0; i < source.length; i++) hash = (hash * 31 + source.charCodeAt(i)) % 1000000007
        return hash + "-" + base.replace(/[^a-zA-Z0-9._-]/g, "_") + ".jpg"
    }

    function fileFor(source) { return cacheDir + "/" + root.nameFor(source) }
    function url(source) {
        return root.done.indexOf(source) >= 0 ? "file://" + root.fileFor(source) : ""
    }

    function ensure(source) {
        if (root.done.indexOf(source) >= 0 || root.queue.indexOf(source) >= 0) return
        root.queue.push(source)
        pump()
    }

    function pump() {
        if (!root.ready || root.busy || root.queue.length === 0) return
        root.current = root.queue.shift()
        root.busy = true
        proc.exec(["ffmpeg", "-y", "-loglevel", "error", "-ss", "1", "-i", root.current,
            "-frames:v", "1", root.fileFor(root.current)])
    }

    Process {
        id: mkdir
        command: ["mkdir", "-p", root.cacheDir]
        onExited: function(code) { root.ready = code === 0; pump() }
    }
    Component.onCompleted: mkdir.running = true

    Process {
        id: proc
        onExited: function(code) {
            if (code === 0 && root.current) root.done.push(root.current)
            root.busy = false
            root.current = ""
            pump()
        }
    }
}
