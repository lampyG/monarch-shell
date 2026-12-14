pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

// Screen recording through wf-recorder (+ slurp for region select).
// Panels only read `recording` / `elapsedText` and call the functions.
Singleton {
    id: root

    readonly property bool recording: rec.running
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
        root._wantRegion = false
        root._monitor = monitor || ""
        delay.restart()
    }
    function startRegion() {
        root._wantRegion = true
        root._monitor = ""
        delay.restart()
    }
    function stop() {
        if (!rec.running || rec.processId <= 0) return
        // Signal only our own wf-recorder; it finalizes the file on SIGINT.
        stopper.command = ["kill", "-INT", String(rec.processId)]
        stopper.running = true
    }
    function toggleAudio() { root.audio = !root.audio }

    function _begin() {
        if (rec.running) return
        // wf-recorder needs an output for a full-screen capture on multi-monitor
        // setups; region captures already carry their own geometry.
        var monitor = root._wantRegion ? "" : (root._monitor ||
            (Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : ""))
        if (!root._wantRegion && !monitor) {
            console.warn("monarch-shell: no output to record on")
            return
        }
        root.lastFile = root.outDir + "/rec_"
            + Qt.formatDateTime(new Date(), "yyyy-MM-dd_HH-mm-ss") + ".mkv"
        // A cancelled slurp exits non-zero, so we never fall back to full screen.
        var script = "mkdir -p \"$1\"; "
            + (root._wantRegion ? "G=\"$(slurp)\" || exit 0; " : "")
            + "exec wf-recorder "
            + (root._wantRegion ? "-g \"$G\" " : "-o \"$3\" ")
            + (root.audio ? "--audio " : "")
            + "-f \"$2\""
        rec.command = ["sh", "-c", script, "sh", root.outDir, root.lastFile, monitor]
        rec.running = true
    }

    IpcHandler {
        target: "recorder"
        function screen() { root.startScreen() }
        function region() { root.startRegion() }
        function stop() { root.stop() }
    }

    Timer { id: delay; interval: 650; onTriggered: root._begin() }

    Process {
        id: rec
        onRunningChanged: root.elapsed = 0
    }

    // wf-recorder only finalizes the file when it receives SIGINT.
    Process { id: stopper }

    Timer {
        interval: 1000
        repeat: true
        running: root.recording
        onTriggered: root.elapsed++
    }
}
