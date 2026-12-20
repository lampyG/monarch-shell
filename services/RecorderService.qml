pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// Screen recording through wf-recorder (+ slurp for region select).
// Panels only read `selecting` / `recording` / `elapsedText` and call functions.
Singleton {
    id: root

    // `selecting` is the slurp phase; `recording` only becomes true once
    // wf-recorder is actually running, so Stop never targets the wrong PID.
    readonly property bool selecting: slurpProc.running
    readonly property bool recording: rec.running
    // Set when wf-recorder or slurp is not installed; UIs can explain why
    // recording is unavailable instead of failing silently.
    property bool missing: false
    readonly property bool ready: !missing
    // "record audio" captures the system output (default sink monitor), not
    // the default input — a microphone normally has no system sound on it.
    property bool audio: false
    property int elapsed: 0
    property string lastFile: ""
    readonly property string elapsedText:
        Math.floor(root.elapsed / 60) + ":" + ("0" + (root.elapsed % 60)).slice(-2)

    readonly property string outDir:
        (Quickshell.env("XDG_VIDEOS_DIR") || (Quickshell.env("HOME") + "/Videos")) + "/Recordings"

    property bool _wantRegion: false
    property string _monitor: ""

    // Short delay so a closing popup is gone before the first frame is taken.
    function startScreen(monitor) {
        if (root.recording || root.selecting) return
        root._wantRegion = false
        root._monitor = monitor || ""
        delay.restart()
    }
    function startRegion() {
        if (root.recording || root.selecting) return
        root._wantRegion = true
        root._monitor = ""
        delay.restart()
    }
    function stop() {
        if (root.selecting) return _signal(slurpProc.processId)
        if (root.recording) _signal(rec.processId)
    }
    function toggleAudio() { root.audio = !root.audio }

    function _signal(pid) {
        if (pid <= 0) return
        killer.command = ["kill", "-INT", String(pid)]
        killer.running = true
    }

    function _nextFile() {
        return root.outDir + "/rec_"
            + Qt.formatDateTime(new Date(), "yyyy-MM-dd_HH-mm-ss") + ".mkv"
    }

    function _begin() {
        if (root.recording || root.selecting) return
        // wf-recorder needs an output for a full-screen capture on multi-monitor
        // setups; region captures carry their own geometry instead.
        var output = root._monitor || FocusState.targetMonitorName
        if (!output) {
            console.warn("monarch-shell: no output to record on")
            return
        }
        root.lastFile = root._nextFile()
        var script = "mkdir -p \"$1\"; exec wf-recorder -o \"$2\" "
            + (root.audio ? "--audio=@DEFAULT_SINK@.monitor " : "") + "-f \"$3\""
        rec.command = ["sh", "-c", script, "sh", root.outDir, output, root.lastFile]
        rec.running = true
    }

    function _beginRegion(geometry) {
        var g = String(geometry || "").trim()
        if (!g) return   // slurp was cancelled; nothing to record
        root.lastFile = root._nextFile()
        var script = "mkdir -p \"$1\"; exec wf-recorder -g \"$2\" "
            + (root.audio ? "--audio=@DEFAULT_SINK@.monitor " : "") + "-f \"$3\""
        rec.command = ["sh", "-c", script, "sh", root.outDir, g, root.lastFile]
        rec.running = true
    }

    IpcHandler {
        target: "recorder"
        function screen() { root.startScreen() }
        function region() { root.startRegion() }
        function stop() { root.stop() }
        function audio() { root.toggleAudio() }
    }

    Timer {
        id: delay
        interval: 650
        onTriggered: {
            if (root._wantRegion) slurpProc.running = true
            else root._begin()
        }
    }

    // Slurp is its own process so its output is captured directly and it can be
    // signalled on its own PID; no orphaned selector after Stop.
    Process {
        id: slurpProc
        // Quickshell gives children an open stdin pipe. slurp reads stdin and
        // blocks on it before drawing anything, so close it explicitly.
        command: ["sh", "-c", "exec slurp < /dev/null"]
        stdinEnabled: false
        stdout: StdioCollector { onStreamFinished: root._beginRegion(text) }
        onExited: function(code) {
            if (code === 127) {
                root.missing = true
                console.warn("monarch-shell: slurp is not installed, region recording is disabled")
            }
            if (code !== 0) root._wantRegion = false
        }
    }

    Process {
        id: rec
        onRunningChanged: root.elapsed = 0
        onExited: function(code) {
            if (code === 127) {
                root.missing = true
                console.warn("monarch-shell: wf-recorder is not installed, recording is disabled")
            }
        }
    }

    Process { id: killer }

    Timer {
        interval: 1000
        repeat: true
        running: root.recording
        onTriggered: root.elapsed++
    }
}
