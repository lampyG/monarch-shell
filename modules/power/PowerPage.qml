import QtQuick
import QtQuick.Layouts
import qs.theme
import qs.components
import qs.core
import qs.services

// Battery, power profile, brightness, night light and airplane mode: the
// settings that matter on the move.
Flickable {
    id: page
    contentHeight: col.implicitHeight
    clip: true

    readonly property var batt: SystemService.battery

    function fmtDuration(seconds) {
        var s = Math.round(seconds)
        if (!(s > 0)) return ""
        var h = Math.floor(s / 3600)
        var m = Math.round((s % 3600) / 60)
        if (m === 60) { h += 1; m = 0 }
        return h > 0 ? h + " h " + (m < 10 ? "0" : "") + m + " min" : m + " min"
    }

    readonly property string batteryState: {
        if (!SystemService.batteryAvailable) return "No battery detected"
        var charging = SystemService.batteryCharging
        if (charging && SystemService.batteryPercent >= 99) return "Fully charged"
        var t = page.batt ? page.fmtDuration(charging ? page.batt.timeToFull : page.batt.timeToEmpty) : ""
        if (charging) return "Charging" + (t !== "" ? "  ·  " + t + " to full" : "")
        return "On battery" + (t !== "" ? "  ·  " + t + " left" : "")
    }

    readonly property var profileLabels: ({
        "power-saver": "Power saver",
        "balanced": "Balanced",
        "performance": "Performance"
    })

    ColumnLayout {
        id: col
        width: page.width - 12
        spacing: Theme.unit

        // ---- battery ---------------------------------------------------------
        Text {
            text: "BATTERY"
            color: Theme.accent
            font { family: Theme.fontUi; pixelSize: Theme.sizeSmall; letterSpacing: 2 }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.unit * 2
            Text {
                text: SystemService.batteryGlyph
                color: SystemService.batteryPercent <= Settings.data.lowBatteryWarn && !SystemService.batteryCharging
                    ? Theme.danger : Theme.accent
                font { family: Theme.fontUi; pixelSize: 28 }
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                Text {
                    visible: SystemService.batteryAvailable
                    text: SystemService.batteryPercent + "%"
                    color: Theme.fg
                    font { family: Theme.fontMono; pixelSize: 22 }
                }
                Text {
                    text: page.batteryState
                    color: Theme.muted
                    font { family: Theme.fontUi; pixelSize: Theme.sizeSmall }
                }
                Text {
                    visible: !!page.batt && page.batt.healthSupported === true
                    text: "Battery health " + (page.batt ? Math.round(page.batt.healthPercentage) : 0) + "%"
                    color: Theme.muted
                    font { family: Theme.fontUi; pixelSize: Theme.sizeSmall }
                }
            }
        }

        Rectangle {
            visible: SystemService.batteryAvailable
            Layout.fillWidth: true
            Layout.preferredHeight: 6
            radius: 3
            color: Qt.rgba(1, 1, 1, 0.1)
            Rectangle {
                width: parent.width * SystemService.batteryPercent / 100
                height: parent.height
                radius: parent.radius
                color: SystemService.batteryPercent <= Settings.data.lowBatteryWarn
                    && !SystemService.batteryCharging ? Theme.danger : Theme.accent
            }
        }

        // ---- power profile ---------------------------------------------------
        Text {
            Layout.topMargin: Theme.unit * 2
            text: "POWER MODE"
            color: Theme.accent
            font { family: Theme.fontUi; pixelSize: Theme.sizeSmall; letterSpacing: 2 }
        }
        SettingsChoice {
            visible: PowerService.profilesAvailable
            Layout.fillWidth: true
            options: PowerService.profiles.map(function (k) { return { key: k, label: page.profileLabels[k] || k } })
            current: PowerService.profile
            onPicked: function(key) { PowerService.setProfile(key) }
        }
        Text {
            visible: !PowerService.profilesAvailable
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: "Power modes need power-profiles-daemon. Install it (pacman -S power-profiles-daemon) and enable the service: systemctl enable --now power-profiles-daemon."
            color: Theme.muted
            font { family: Theme.fontUi; pixelSize: Theme.sizeSmall }
        }

        // ---- low battery -----------------------------------------------------
        Text {
            visible: SystemService.batteryAvailable
            Layout.topMargin: Theme.unit * 2
            text: "LOW BATTERY"
            color: Theme.accent
            font { family: Theme.fontUi; pixelSize: Theme.sizeSmall; letterSpacing: 2 }
        }
        SettingsToggle {
            visible: SystemService.batteryAvailable
            Layout.fillWidth: true
            label: "Low battery alerts"
            detail: "Send a notification at the levels below"
            checked: Settings.data.lowBatteryNotify
            onToggled: Settings.set("lowBatteryNotify", !Settings.data.lowBatteryNotify)
        }
        SettingsSlider {
            visible: SystemService.batteryAvailable && Settings.data.lowBatteryNotify
            Layout.fillWidth: true
            label: "Warn at"
            from: 5
            to: 50
            suffix: "%"
            value: Settings.data.lowBatteryWarn
            onMoved: function(v) { Settings.set("lowBatteryWarn", v) }
        }
        SettingsSlider {
            visible: SystemService.batteryAvailable && Settings.data.lowBatteryNotify
            Layout.fillWidth: true
            label: "Critical at"
            from: 3
            to: Math.max(4, Settings.data.lowBatteryWarn - 1)
            suffix: "%"
            value: Settings.data.lowBatteryCritical
            onMoved: function(v) { Settings.set("lowBatteryCritical", v) }
        }
        SettingsToggle {
            visible: SystemService.batteryAvailable && PowerService.profilesAvailable
            Layout.fillWidth: true
            label: "Switch to power saver when low"
            detail: "At the warning level, while unplugged"
            checked: Settings.data.lowBatterySaver
            onToggled: Settings.set("lowBatterySaver", !Settings.data.lowBatterySaver)
        }

        // ---- display ---------------------------------------------------------
        Text {
            Layout.topMargin: Theme.unit * 2
            text: "DISPLAY"
            color: Theme.accent
            font { family: Theme.fontUi; pixelSize: Theme.sizeSmall; letterSpacing: 2 }
        }
        SettingsSlider {
            visible: PowerService.brightnessAvailable
            Layout.fillWidth: true
            label: "Screen brightness"
            percent: true
            value: PowerService.brightness
            onMoved: function(v) { PowerService.setBrightness(v) }
        }
        SettingsSlider {
            visible: PowerService.kbdAvailable
            Layout.fillWidth: true
            label: "Keyboard backlight"
            from: 0
            to: PowerService.kbdMax
            suffix: "/ " + PowerService.kbdMax
            value: PowerService.kbdLevel
            onMoved: function(v) { PowerService.setKbd(v) }
        }
        Text {
            visible: !PowerService.brightnessAvailable
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: "No controllable screen backlight found. Install brightnessctl (pacman -S brightnessctl); on an external monitor use ddcutil instead."
            color: Theme.muted
            font { family: Theme.fontUi; pixelSize: Theme.sizeSmall }
        }

        SettingsToggle {
            visible: PowerService.nightLightAvailable
            Layout.fillWidth: true
            label: "Night light"
            detail: "Warmer colours for the evening (hyprsunset)"
            checked: PowerService.nightLight
            onToggled: PowerService.toggleNightLight()
        }
        SettingsSlider {
            visible: PowerService.nightLightAvailable
            Layout.fillWidth: true
            label: "Night light temperature"
            from: 2500
            to: 6500
            suffix: "K"
            value: Settings.data.nightLightTemp
            onMoved: function(v) { PowerService.setNightTemp(v) }
        }
        Text {
            visible: !PowerService.nightLightAvailable
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: "Night light needs hyprsunset (pacman -S hyprsunset)."
            color: Theme.muted
            font { family: Theme.fontUi; pixelSize: Theme.sizeSmall }
        }

        // ---- radios ----------------------------------------------------------
        Text {
            Layout.topMargin: Theme.unit * 2
            text: "RADIOS"
            color: Theme.accent
            font { family: Theme.fontUi; pixelSize: Theme.sizeSmall; letterSpacing: 2 }
        }
        SettingsToggle {
            Layout.fillWidth: true
            label: "Airplane mode"
            detail: "Turns Wi-Fi and Bluetooth off together"
            checked: PowerService.airplane
            onToggled: PowerService.toggleAirplane()
        }

        Text {
            Layout.fillWidth: true
            Layout.topMargin: Theme.unit
            wrapMode: Text.WordWrap
            text: "Bind brightness and mode keys with: qs -c monarch-shell ipc call monarch-power brightnessUp | brightnessDown | kbdCycle | cycleProfile | toggleNightLight | toggleAirplane"
            color: Theme.muted
            font { family: Theme.fontMono; pixelSize: 10 }
        }
    }
}
