pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Live audio spectrum from `cava`, shared by every visualizer widget. cava
// only runs while at least one widget is on screen (acquire/release), and its
// raw ASCII output is parsed into normalised bars plus a few beat helpers.
Singleton {
    id: root

    readonly property int barCount: 128

    // 0..1 per bar, low to high frequency.
    property var bars: []
    // Mean of the lowest bars, 0..1 (kick / bass energy).
    property real bass: 0
    // Mean of every bar, 0..1.
    property real level: 0
    // Jumps up on a detected beat, then decays; 0..1.
    property real pulse: 0
    // Counts detected beats, handy for "change something every few beats".
    property int beatCount: 0

    property int consumers: 0
    property bool missing: false                 // cava is not installed
    property bool failed: false                  // cava exited with an error; retried shortly
    readonly property bool ready: !missing && !failed

    function acquire() { root.consumers += 1 }
    function release() { root.consumers = Math.max(0, root.consumers - 1) }

    property real _bassAvg: 0
    property real _lastBeat: 0

    function ingest(line) {
        var parts = line.split(";")
        var out = []
        var sum = 0
        for (var i = 0; i < parts.length; i++) {
            if (parts[i] === "") continue
            var v = Math.max(0, Math.min(1, Number(parts[i]) / 1000))
            out.push(v)
            sum += v
        }
        if (out.length === 0) return

        var bassN = Math.max(1, Math.min(6, out.length))
        var bassSum = 0
        for (var b = 0; b < bassN; b++) bassSum += out[b]
        var bassNow = bassSum / bassN

        // Beat = bass jumping clearly above its own slow average.
        var now = Date.now()
        var avg = root._bassAvg
        var strength = bassNow - avg
        if (bassNow > 0.2 && bassNow > avg * 1.3 + 0.04 && now - root._lastBeat > 170) {
            root.pulse = Math.min(1, 0.55 + strength * 1.6)
            root.beatCount += 1
            root._lastBeat = now
        } else {
            root.pulse = root.pulse * 0.88
        }
        root._bassAvg = avg * 0.95 + bassNow * 0.05

        root.bass = bassNow
        root.level = sum / out.length
        root.bars = out
    }

    function reset() {
        root.bars = []
        root.bass = 0
        root.level = 0
        root.pulse = 0
    }

    Process {
        id: cava
        running: root.consumers > 0 && !root.missing && !root.failed
        // The config is written to a temp file that is removed once cava has
        // read it, then cava replaces the shell so stopping it stops cava.
        command: ["sh", "-c",
            "cfg=$(mktemp) || exit 1\n"
            + "cat > \"$cfg\" <<'EOF'\n"
            + "[general]\n"
            + "bars = " + root.barCount + "\n"
            + "framerate = 60\n"
            + "autosens = 1\n"
            + "[input]\n"
            + "method = pipewire\n"
            + "source = auto\n"
            + "[output]\n"
            + "method = raw\n"
            + "raw_target = /dev/stdout\n"
            + "data_format = ascii\n"
            + "ascii_max_range = 1000\n"
            + "bar_delimiter = 59\n"
            + "frame_delimiter = 10\n"
            + "channels = mono\n"
            + "[smoothing]\n"
            + "noise_reduction = 50\n"
            + "EOF\n"
            + "(sleep 2; rm -f \"$cfg\") >/dev/null 2>&1 &\n"
            + "exec cava -p \"$cfg\"\n"
        ]
        stdout: SplitParser {
            splitMarker: "\n"
            onRead: function(data) { root.ingest(data) }
        }
        onExited: function(code, status) {
            root.reset()
            if (root.consumers === 0) return
            if (code === 127) {
                root.missing = true
                console.warn("monarch-shell: cava is not installed, the audio visualizer is disabled")
            } else {
                root.failed = true
                retry.restart()
            }
        }
    }

    // Try again a few seconds after cava stops by itself (for example when
    // PipeWire restarts).
    Timer {
        id: retry
        interval: 5000
        onTriggered: root.failed = false
    }
}
