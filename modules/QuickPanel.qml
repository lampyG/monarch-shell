import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Mpris
import qs.theme
import qs.components
import qs.core
import qs.services

// Bottom surface at 75% of the screen: quick settings, audio, media and the
// frame controls the user asked to be configurable.
Item {
    id: quick
    anchors.fill: parent

    readonly property var player: Mpris.players.values.length > 0 ? Mpris.players.values[0] : null

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Theme.unit * 2
        spacing: Theme.unit

        Text {
            text: "QUICK SETTINGS"
            color: Theme.accent
            font { family: Theme.fontUi; pixelSize: Theme.sizeHeading }
            Layout.bottomMargin: Theme.unit
        }

        RowLayout {
            spacing: Theme.unit * 2
            IconButton {
                glyph: "\uf1eb"
                label: SystemService.wifiOn ? "Wi-Fi" : "Wi-Fi off"
                tint: SystemService.wifiOn ? Theme.fg : Theme.muted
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
                glyph: SystemService.muted ? "\uf026" : "\uf028"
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

        Text {
            text: "FRAME"
            color: Theme.muted
            font { family: Theme.fontUi; pixelSize: Theme.sizeSmall }
        }
        RowLayout {
            spacing: Theme.unit * 2
            Text {
                text: "thickness"
                color: Theme.muted
                font { family: Theme.fontUi; pixelSize: Theme.sizeBody }
                Layout.preferredWidth: 66
            }
            VolumeSlider {
                Layout.fillWidth: true
                value: (Settings.data.frameThickness - 4) / 36
                onMoved: function(v) { Settings.set("frameThickness", 4 + v * 36) }
            }
            Text {
                text: Math.round(Settings.data.frameThickness) + "px"
                color: Theme.fg
                font { family: Theme.fontMono; pixelSize: Theme.sizeSmall }
                Layout.preferredWidth: 36
            }
        }
        RowLayout {
            spacing: Theme.unit * 2
            Text {
                text: "rounding"
                color: Theme.muted
                font { family: Theme.fontUi; pixelSize: Theme.sizeBody }
                Layout.preferredWidth: 66
            }
            VolumeSlider {
                Layout.fillWidth: true
                value: Settings.data.frameRounding / 120
                onMoved: function(v) { Settings.set("frameRounding", v * 120) }
            }
            Text {
                text: Math.round(Settings.data.frameRounding) + "px"
                color: Theme.fg
                font { family: Theme.fontMono; pixelSize: Theme.sizeSmall }
                Layout.preferredWidth: 36
            }
        }
        RowLayout {
            spacing: Theme.unit * 2
            Text {
                text: "transparency"
                color: Theme.muted
                font { family: Theme.fontUi; pixelSize: Theme.sizeBody }
                Layout.preferredWidth: 76
            }
            VolumeSlider {
                Layout.fillWidth: true
                value: Settings.data.shellTransparency || 0
                onMoved: function(v) { Settings.set("shellTransparency", v) }
            }
            Text {
                text: Math.round((Settings.data.shellTransparency || 0) * 100) + "%"
                color: Theme.fg
                font { family: Theme.fontMono; pixelSize: Theme.sizeSmall }
                Layout.preferredWidth: 36
            }
        }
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
        }
    }
}
