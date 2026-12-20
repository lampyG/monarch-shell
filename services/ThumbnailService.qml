pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Lazily extracts a still frame for video wallpapers so the scroller can show
// a thumbnail for every entry. One process at a time, cached under cachePath.
Singleton {
    id: root

    // Sources with a finished thumbnail. Always reassigned (never mutated in
    // place) so bindings that read it update when a new thumbnail lands.
    property var done: []
    // Sources ffmpeg could not thumbnail. They are retried once after a
    // minute (the file may have been mid-download); a second failure is final.
    property var failed: []
    property var retried: []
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

    function ensure(source) {
        if (root.done.indexOf(source) >= 0 || root.failed.indexOf(source) >= 0
            || root.queue.indexOf(source) >= 0 || source === root.current) return
        root.queue.push(source)
        pump()
    }

    function pump() {
        if (!root.ready || root.busy || root.queue.length === 0) return
        root.current = root.queue.shift()
        root.busy = true
        // Seek one second in to skip black intro frames; clips shorter than
        // that produce no frame, so fall back to the first frame.
        var script = 'ffmpeg -nostdin -y -loglevel error -ss 1 -i "$1" -frames:v 1 "$2" && [ -s "$2" ] || '
            + 'ffmpeg -nostdin -y -loglevel error -i "$1" -frames:v 1 "$2"'
        proc.exec(["sh", "-c", script, "sh", root.current, root.fileFor(root.current)])
    }

    property var retryList: []
    Timer {
        id: retryTimer
        interval: 60000
        onTriggered: {
            var list = root.retryList
            root.retryList = []
            list.forEach(function(src) { if (root.queue.indexOf(src) < 0) root.queue.push(src) })
            root.pump()
        }
    }

    Process {
        id: mkdir
        command: ["mkdir", "-p", root.cacheDir]
        onExited: function(code) { root.ready = code === 0; root.pump() }
    }
    Component.onCompleted: mkdir.running = true

    Process {
        id: proc
        onExited: function(code) {
            if (root.current) {
                if (code === 0) root.done = root.done.concat([root.current])
                else if (root.retried.indexOf(root.current) < 0) {
                    root.retried = root.retried.concat([root.current])
                    root.retryList = root.retryList.concat([root.current])
                    retryTimer.restart()
                } else root.failed = root.failed.concat([root.current])
            }
            root.busy = false
            root.current = ""
            root.pump()
        }
    }
}
