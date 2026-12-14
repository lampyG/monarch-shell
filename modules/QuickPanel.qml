import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Mpris
import qs.theme
import qs.components
import qs.core
import qs.services

// Bottom surface: one-tap access to the things you change all the time —
// Wi-Fi, Bluetooth, sound, media and the shell switches. Deeper configuration
// lives in the standalone Settings window.
Item {
    id: quick
    anchors.fill: parent
    property var screen: null   // the monitor this panel is on, for recordings

    readonly property var player: Mpris.players.values.length > 0 ? Mpris.players.values[0] : null

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Theme.unit * 2
        spacing: Theme.unit

        // Connectivity.
        RowLayout {
            spacing: Theme.unit * 2
            IconButton {
                glyph: "\uf1eb"
                label: SystemService.wifiOn ? "Wi-Fi" : "Wi-Fi off"
                tint: SystemService.wifiOn ? Theme.fg : Theme.muted
                selected: SystemService.wifiOn
                onClicked: SystemService.toggleWifi()
            }
            Text {
                text: SystemService.wifiOn ? SystemService.wifiSsid : "disabled"
                color: Theme.muted
                elide: Text.ElideRight
                Layout.fillWidth: true
                font { family: Theme.fontUi; pixelSize: Theme.sizeBody }
            }
        }

        RowLayout {
            spacing: Theme.unit * 2
            IconButton {
                glyph: "\uf23a"
                label: SystemService.bluetoothOn ? "Bluetooth" : "Bluetooth off"
                tint: SystemService.bluetoothOn ? Theme.fg : Theme.muted
                selected: SystemService.bluetoothOn
                onClicked: SystemService.toggleBluetooth()
            }
            Text {
                text: SystemService.bluetoothOn ? "on" : "off"
                color: Theme.muted
                Layout.fillWidth: true
                font { family: Theme.fontUi; pixelSize: Theme.sizeBody }
            }
        }

        RowLayout {
            spacing: Theme.unit * 2
            IconButton {
                glyph: SystemService.muted ? "\uf026" : "\uf028"
                tint: SystemService.muted ? Theme.muted : Theme.fg
                onClicked: SystemService.toggleMute()
            }
            VolumeSlider {
                Layout.fillWidth: true
                value: SystemService.muted ? 0 : SystemService.volume
                onMoved: function(v) { SystemService.setVolume(v) }
            }
            Text {
                text: Math.round(SystemService.volume * 100) + "%"
                color: Theme.muted
                font { family: Theme.fontMono; pixelSize: Theme.sizeSmall }
                Layout.preferredWidth: 36
            }
        }

        Rectangle {
            Layout.fillWidth: true
            height: 1
            color: Theme.borderSubtle
        }

        RowLayout {
            spacing: Theme.unit * 2
            IconButton { glyph: "\uf060"; tint: Theme.muted; onClicked: if (quick.player) quick.player.previous() }
            IconButton {
                glyph: quick.player && quick.player.isPlaying ? "\uf04c" : "\uf04b"
                tint: Theme.accent
                onClicked: if (quick.player) quick.player.togglePlaying()
            }
            IconButton { glyph: "\uf061"; tint: Theme.muted; onClicked: if (quick.player) quick.player.next() }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                Text {
                    text: quick.player ? quick.player.trackTitle : "No media"
                    color: Theme.fg
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                    font { family: Theme.fontUi; pixelSize: Theme.sizeBody }
                }
                Text {
                    text: quick.player ? quick.player.trackArtist : ""
                    color: Theme.muted
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                    font { family: Theme.fontUi; pixelSize: Theme.sizeSmall }
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            height: 1
            color: Theme.borderSubtle
        }

        // Shell switches.
        GridLayout {
            Layout.fillWidth: true
            columns: 2
            columnSpacing: Theme.unit
            rowSpacing: Theme.unit

            IconButton {
                Layout.fillWidth: true
                glyph: "\uf1fc"
                label: Theme.glass ? "theme: glass" : "theme: monarch"
                selected: Theme.glass
                tint: Theme.muted
                onClicked: Settings.set("theme", Theme.glass ? "monarch" : "glass")
            }
            IconButton {
                Layout.fillWidth: true
                glyph: DesktopWidgetState.editMode ? "\uf00c" : "\uf0c8"
                label: "edit desktop widgets"
                selected: DesktopWidgetState.editMode
                tint: Theme.muted
                onClicked: {
                    ShellState.closeAll()
                    DesktopWidgetState.toggleEdit()
                }
            }
            IconButton {
                Layout.fillWidth: true
                glyph: Settings.data.hideContour ? "\uf070" : "\uf06e"
                label: "hide contour"
                selected: Settings.data.hideContour
                tint: Theme.muted
                onClicked: Settings.set("hideContour", !Settings.data.hideContour)
            }
            IconButton {
                Layout.fillWidth: true
                glyph: "\uf11c"
                label: Settings.data.reduceMotion ? "reduced motion: on" : "reduced motion: off"
                selected: Settings.data.reduceMotion
                tint: Theme.muted
                onClicked: Settings.set("reduceMotion", !Settings.data.reduceMotion)
            }
            // Screen recording. Idle: pick region / full screen; recording: one stop button.
            IconButton {
                Layout.fillWidth: true
                visible: !RecorderService.recording
                glyph: "\uf125"
                label: RecorderService.selecting ? "cancel selection" : "record region"
                tint: RecorderService.selecting ? Theme.accent : Theme.muted
                onClicked: {
                    if (RecorderService.selecting) {
                        RecorderService.stop()
                        return
                    }
                    ShellState.closeAll()
                    RecorderService.startRegion()
                }
            }
            IconButton {
                Layout.fillWidth: true
                visible: !RecorderService.recording && !RecorderService.selecting
                glyph: "\uf108"
                label: "record screen"
                tint: Theme.muted
                onClicked: {
                    ShellState.closeAll()
                    RecorderService.startScreen(quick.screen ? quick.screen.name : "")
                }
            }
            IconButton {
                Layout.columnSpan: 2
                Layout.fillWidth: true
                visible: !RecorderService.recording && !RecorderService.selecting
                glyph: "\uf130"
                label: RecorderService.audio ? "record audio: on" : "record audio: off"
                selected: RecorderService.audio
                tint: Theme.muted
                onClicked: RecorderService.toggleAudio()
            }
            IconButton {
                Layout.columnSpan: 2
                Layout.fillWidth: true
                visible: RecorderService.recording
                glyph: "\uf04d"
                label: "stop recording  " + RecorderService.elapsedText
                selected: true
                tint: "#ff5555"
                onClicked: RecorderService.stop()
            }
            IconButton {
                Layout.columnSpan: 2
                Layout.fillWidth: true
                glyph: "\uf013"
                label: "open settings"
                tint: Theme.muted
                onClicked: ShellState.show("settings")
            }
        }
    }
}
