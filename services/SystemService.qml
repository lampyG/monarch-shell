pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import Quickshell.Bluetooth

// All system access lives here: audio, Wi-Fi, Bluetooth, battery and keyboard layout.
// Widgets only read properties and call functions.
Singleton {
    id: root

    PwObjectTracker { objects: [Pipewire.defaultAudioSink] }
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property real volume: sink && sink.audio ? sink.audio.volume : 0
    readonly property bool muted: sink && sink.audio ? sink.audio.muted : false

    function setVolume(value) {
        if (!sink || !sink.audio) return
        var v = Math.max(0, Math.min(1, value))
        sink.audio.volume = v
        // Raising the volume while muted should be audible, as in any mixer.
        if (v > 0 && sink.audio.muted) sink.audio.muted = false
    }
    function toggleMute() {
        if (sink && sink.audio) sink.audio.muted = !sink.audio.muted
    }

    // UPower's aggregate device; it is null on machines without a battery.
    readonly property var battery: UPower.displayDevice
    readonly property bool batteryAvailable: battery !== null && battery !== undefined
        && battery.percentage > 0
    // UPower reports a 0..1 fraction, not 0..100.
    readonly property int batteryPercent: battery ? Math.round(battery.percentage * 100) : 0
    readonly property bool batteryCharging: battery && (
        battery.state === UPowerDeviceState.Charging
        || battery.state === UPowerDeviceState.FullyCharged)
    readonly property string batteryGlyph: batteryCharging ? "\uf1e6"
        : batteryPercent >= 75 ? "\uf240"
        : batteryPercent >= 50 ? "\uf241"
        : batteryPercent >= 25 ? "\uf242"
        : batteryPercent >= 10 ? "\uf243" : "\uf244"

    // Dependency status, for UIs that want to explain why a control is inert.
    property bool nmcliMissing: false
    property bool hyprctlMissing: false
    readonly property bool wifiAvailable: !nmcliMissing
    readonly property bool layoutAvailable: !hyprctlMissing

    property bool wifiOn: true
    property string wifiSsid: ""
    // Active keymap name as Hyprland reports it, e.g. "English (US)".
    property string kbLayout: ""
    readonly property string kbCode: {
        if (kbLayout === "") return "??"
        if (kbLayout.startsWith("English")) return "EN"
        if (kbLayout.startsWith("Ukrainian")) return "UA"
        if (kbLayout.startsWith("Russian")) return "RU"
        return kbLayout.substring(0, 2).toUpperCase()
    }

    // nmcli only accepts on|off here. Flip the shown state at once; the probe
    // that follows corrects it if the radio refuses (e.g. a hardware switch).
    function toggleWifi() {
        var want = !wifiOn
        wifiOn = want
        runner.exec(["nmcli", "radio", "wifi", want ? "on" : "off"])
        wifiRecheck.restart()
    }

    // BlueZ adapter from Quickshell's Bluetooth singleton. `enabled` is a
    // writable property, so toggling it needs no external process.
    readonly property var btAdapter: Bluetooth.defaultAdapter
    readonly property bool bluetoothOn: btAdapter ? btAdapter.enabled : false
    function toggleBluetooth() {
        if (btAdapter) btAdapter.enabled = !btAdapter.enabled
    }

    function cycleLayout() { runner.exec(["hyprctl", "switchxkblayout", "all", "next"]) }
    function exec(command) { runner.exec(command) }

    Process {
        id: wifiProbe
        command: ["sh", "-c", "nmcli -t -f WIFI radio; nmcli -t -f active,ssid dev wifi | grep '^yes:' | head -1"]
        stdout: StdioCollector {
            onStreamFinished: {
                var lines = text.split("\n")
                if (lines.length > 0) root.wifiOn = lines[0].trim() === "enabled"
                root.wifiSsid = lines.length > 1 && lines[1].indexOf(":") >= 0
                    ? lines[1].slice(lines[1].indexOf(":") + 1).trim() : ""
            }
        }
        onExited: function(code) {
            if (code === 127) {
                root.nmcliMissing = true
                console.warn("monarch-shell: nmcli is not installed, Wi-Fi controls are disabled")
            }
        }
    }

    Process {
        id: kbProbe
        command: ["hyprctl", "devices", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var keyboards = JSON.parse(text).keyboards
                    var main = keyboards.find(function(k) { return k.main }) || keyboards[0]
                    root.kbLayout = main.active_keymap
                } catch (e) {
                    root.kbLayout = ""
                }
            }
        }
        onExited: function(code) {
            if (code === 127) {
                root.hyprctlMissing = true
                console.warn("monarch-shell: hyprctl is not installed, keyboard layout controls are disabled")
            }
        }
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "activelayout" && !kbProbe.running) kbProbe.running = true
        }
    }

    property bool kbProbed: false

    Process { id: runner }

    // NetworkManager pushes changes through `nmcli monitor`; a burst of lines
    // (one connect emits several) is collapsed into one probe. The slow timer
    // below is only a safety net for a monitor process that died.
    Process {
        id: nmMonitor
        command: ["nmcli", "monitor"]
        running: !root.nmcliMissing
        stdout: SplitParser { onRead: wifiDebounce.restart() }
        onExited: function(code) {
            if (code === 127) {
                root.nmcliMissing = true
            } else if (!root.nmcliMissing) {
                // NetworkManager restarted or the monitor died: reconnect later.
                monitorRetry.restart()
            }
        }
    }
    Timer { id: monitorRetry; interval: 10000; onTriggered: if (!root.nmcliMissing) nmMonitor.running = true }
    // Verifies a toggle once NetworkManager has had time to apply it.
    Timer {
        id: wifiRecheck
        interval: 900
        onTriggered: if (!wifiProbe.running) wifiProbe.running = true
    }

    Timer {
        id: wifiDebounce
        interval: 300
        onTriggered: if (!wifiProbe.running) wifiProbe.running = true
    }

    Timer {
        interval: nmMonitor.running ? 120000 : 10000
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: {
            if (!wifiProbe.running) wifiProbe.running = true
            // The layout is event-driven (activelayout); probe it once, not every 10 s.
            if (!kbProbe.running && !root.kbProbed) { root.kbProbed = true; kbProbe.running = true }
        }
    }
}
