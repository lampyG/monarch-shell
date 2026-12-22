pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// Everything a laptop needs away from the wall: screen and keyboard
// brightness, power profiles, airplane mode, night light and low-battery
// alerts. Battery readings themselves stay in SystemService (UPower).
//
// External tools, all optional and probed at start-up:
//   brightnessctl           screen and keyboard backlight
//   power-profiles-daemon   powerprofilesctl
//   hyprsunset              night light
//   libnotify               notify-send, for low-battery alerts
Singleton {
    id: root

    // ---- screen brightness --------------------------------------------------
    property bool brightnessAvailable: false
    property real brightness: 0.5            // 0..1
    property real _wantBrightness: -1

    function setBrightness(fraction) {
        if (!brightnessAvailable) return
        // Never allow a fully dark panel; it is hard to recover from blind.
        _wantBrightness = Math.max(0.01, Math.min(1, fraction))
        brightness = _wantBrightness
        brightnessApply.restart()
    }
    function stepBrightness(delta) { setBrightness(brightness + delta) }

    Timer {
        id: brightnessApply
        interval: 50
        onTriggered: {
            if (brightnessSet.running) { brightnessApply.restart(); return }
            brightnessSet.command = ["brightnessctl", "-q", "-c", "backlight", "set",
                                     Math.round(root._wantBrightness * 100) + "%"]
            brightnessSet.running = true
        }
    }
    Process { id: brightnessSet; onExited: root._wantBrightness = -1 }

    Process {
        id: brightnessProbe
        command: ["brightnessctl", "-m", "-c", "backlight"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                // name,class,current,percent,max
                var f = text.trim().split("\n")[0].split(",")
                if (f.length < 5) return
                root.brightnessAvailable = true
                var pct = parseInt(f[3])
                // Do not fight the slider while the user is dragging it.
                if (!isNaN(pct) && root._wantBrightness < 0) root.brightness = pct / 100
            }
        }
    }
    Timer {
        interval: 5000
        repeat: true
        running: root.brightnessAvailable
        onTriggered: if (!brightnessProbe.running) brightnessProbe.running = true
    }

    // ---- keyboard backlight -------------------------------------------------
    property bool kbdAvailable: false
    property int kbdLevel: 0
    property int kbdMax: 1

    function setKbd(level) {
        if (!kbdAvailable) return
        kbdLevel = Math.max(0, Math.min(kbdMax, Math.round(level)))
        kbdSet.command = ["brightnessctl", "-q", "-d", "*kbd_backlight", "set", String(kbdLevel)]
        if (!kbdSet.running) kbdSet.running = true
    }
    // Wraps around: off -> ... -> max -> off, like the hardware key.
    function cycleKbd() { setKbd(kbdLevel >= kbdMax ? 0 : kbdLevel + 1) }

    Process { id: kbdSet }
    Process {
        id: kbdProbe
        command: ["brightnessctl", "-m", "-d", "*kbd_backlight"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                // name,class,current,percent,max
                var f = text.trim().split("\n")[0].split(",")
                if (f.length < 5) return
                var cur = parseInt(f[2])
                var max = parseInt(f[4])
                if (isNaN(cur) || isNaN(max) || max < 1) return
                root.kbdAvailable = true
                root.kbdMax = max
                root.kbdLevel = cur
            }
        }
    }

    // ---- power profiles -----------------------------------------------------
    // "power-saver" | "balanced" | "performance"; `profiles` lists what the
    // hardware offers (performance is missing on many machines).
    property bool profilesAvailable: false
    property string profile: "balanced"
    property var profiles: []

    function setProfile(key) {
        if (!profilesAvailable || profiles.indexOf(key) < 0) return
        profile = key
        profileSet.command = ["powerprofilesctl", "set", key]
        if (!profileSet.running) profileSet.running = true
    }
    function cycleProfile() {
        if (!profilesAvailable || profiles.length === 0) return
        var order = ["power-saver", "balanced", "performance"].filter(function (k) {
            return profiles.indexOf(k) >= 0
        })
        var i = order.indexOf(profile)
        setProfile(order[(i + 1) % order.length])
    }

    Process {
        id: profileSet
        onExited: profileProbe.running = true
    }
    Process {
        id: profileProbe
        command: ["powerprofilesctl", "list"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                var found = []
                var active = ""
                var lines = text.split("\n")
                for (var i = 0; i < lines.length; i++) {
                    var m = /^(\*?)\s*([a-z][a-z-]*):\s*$/.exec(lines[i])
                    if (!m) continue
                    found.push(m[2])
                    if (m[1] === "*") active = m[2]
                }
                if (found.length === 0) return
                root.profiles = found
                root.profilesAvailable = true
                if (active !== "") root.profile = active
            }
        }
    }
    Timer {
        interval: 15000
        repeat: true
        running: root.profilesAvailable
        onTriggered: if (!profileProbe.running && !profileSet.running) profileProbe.running = true
    }

    // ---- airplane mode ------------------------------------------------------
    // Derived: airplane mode is on when both radios are off.
    readonly property bool airplane: !SystemService.wifiOn && !SystemService.bluetoothOn

    function setAirplane(on) {
        var bt = SystemService.btAdapter
        if (on) {
            if (SystemService.wifiOn) SystemService.toggleWifi()
            if (bt && bt.enabled) bt.enabled = false
        } else {
            if (!SystemService.wifiOn) SystemService.toggleWifi()
            if (bt && !bt.enabled) bt.enabled = true
        }
    }
    function toggleAirplane() { setAirplane(!airplane) }

    // ---- night light --------------------------------------------------------
    property bool nightLightAvailable: false
    property bool nightLight: false

    function toggleNightLight() { if (nightLightAvailable) nightLight = !nightLight }
    function setNightTemp(kelvin) {
        Settings.set("nightLightTemp", kelvin)
        // hyprsunset takes the temperature as an argument, so restart it.
        if (nightLight) {
            nightLight = false
            nightRestart.restart()
        }
    }

    Timer { id: nightRestart; interval: 300; onTriggered: root.nightLight = true }
    Process {
        id: nightProbe
        command: ["sh", "-c", "command -v hyprsunset"]
        running: true
        onExited: function(code) { root.nightLightAvailable = code === 0 }
    }
    Process {
        id: nightProc
        command: ["hyprsunset", "-t", String(Math.round(Settings.data.nightLightTemp))]
        running: root.nightLight && root.nightLightAvailable
    }

    // ---- low-battery alerts -------------------------------------------------
    // 0 = fine, 1 = warned, 2 = critical. Resets once charging or recovered.
    property int _alertLevel: 0

    function _checkBattery() {
        if (!SystemService.batteryAvailable) return
        var p = SystemService.batteryPercent
        var warn = Settings.data.lowBatteryWarn
        var crit = Settings.data.lowBatteryCritical
        if (SystemService.batteryCharging || p > warn + 3) { _alertLevel = 0; return }
        if (p <= crit && _alertLevel < 2) {
            _alertLevel = 2
            _notify("critical", "Battery critically low", p + "% left. Plug in now.")
        } else if (p <= warn && _alertLevel < 1) {
            _alertLevel = 1
            _notify("normal", "Battery low", p + "% left.")
            if (Settings.data.lowBatterySaver && profilesAvailable) setProfile("power-saver")
        }
    }
    function _notify(urgency, title, body) {
        if (!Settings.data.lowBatteryNotify) return
        SystemService.exec(["notify-send", "-u", urgency, "-a", "Battery", title, body])
    }

    Timer {
        interval: 30000
        repeat: true
        running: SystemService.batteryAvailable
        onTriggered: root._checkBattery()
    }
    Connections {
        target: SystemService
        function onBatteryPercentChanged() { root._checkBattery() }
        function onBatteryChargingChanged() { root._checkBattery() }
    }

    // ---- shortcuts ----------------------------------------------------------
    // Bind these to the laptop's brightness and mode keys, e.g.
    //   qs -c monarch-shell ipc call monarch-power brightnessUp
    IpcHandler {
        target: "monarch-power"
        function brightnessUp() { root.stepBrightness(0.05) }
        function brightnessDown() { root.stepBrightness(-0.05) }
        function kbdCycle() { root.cycleKbd() }
        function cycleProfile() { root.cycleProfile() }
        function toggleNightLight() { root.toggleNightLight() }
        function toggleAirplane() { root.toggleAirplane() }
    }
}
