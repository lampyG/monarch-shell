import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.SystemTray
import qs.theme
import qs.components
import qs.core
import qs.services

// Content of the docked top surface: workspaces, title, tray, Wi-Fi,
// volume, keyboard layout; clock is centered.
Item {
    id: bar
    required property var screen
    anchors.fill: parent

    SystemClock { id: clock; precision: SystemClock.Minutes }
    readonly property int activeWorkspace: {
        var m = Hyprland.monitorFor(bar.screen)
        return m && m.activeWorkspace ? m.activeWorkspace.id : -1
    }
    readonly property string title: Hyprland.activeToplevel ? Hyprland.activeToplevel.title : ""

    readonly property var numerals: ["一", "二", "三", "四", "五", "六", "七", "八", "九"]

    // LEFT — launcher, workspaces, focused window.
    RowLayout {
        id: leftRow
        x: Theme.unit
        y: Theme.unit
        width: Math.max(0, (bar.width - clockText.width) / 2 - Theme.unit * 2)
        height: Math.max(0, bar.height - Theme.unit * 2)
        spacing: Theme.unit

        IconButton {
            glyph: "\uf013"
            tint: Theme.muted
            Layout.alignment: Qt.AlignVCenter
            onClicked: ShellState.show("launcher")
        }

        Row {
            spacing: 2
            Layout.alignment: Qt.AlignVCenter
            Repeater {
                model: Hyprland.workspaces
                delegate: Rectangle {
                    required property var modelData
                    visible: modelData.id > 0 && modelData.id <= 9
                    width: 26
                    height: 24
                    radius: Theme.radiusS
                    color: modelData.id === bar.activeWorkspace
                        ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.24)
                        : "transparent"
                    Text {
                        anchors.centerIn: parent
                        text: bar.numerals[Math.min(8, Math.max(0, modelData.id - 1))]
                        color: modelData.id === bar.activeWorkspace ? Theme.accent : Theme.muted
                        font { family: Theme.fontUi; pixelSize: Theme.sizeBody }
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: Hyprland.dispatch("workspace " + modelData.id)
                    }
                }
            }
        }

        Item { width: Theme.unit; Layout.alignment: Qt.AlignVCenter }

        Text {
            id: titleText
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            text: bar.title
            elide: Text.ElideRight
            color: Theme.muted
            font { family: Theme.fontUi; pixelSize: Theme.sizeBody }
        }
    }

    // RIGHT — status tray + controls, packed at the right edge.
    RowLayout {
        id: rightRow
        x: (bar.width + clockText.width) / 2 + Theme.unit
        y: Theme.unit
        width: Math.max(0, bar.width - (bar.width + clockText.width) / 2 - Theme.unit * 2)
        height: Math.max(0, bar.height - Theme.unit * 2)
        spacing: Theme.unit

        Item { Layout.fillWidth: true }

        // Status-notifier icons.
        Row {
            spacing: 2
            Layout.alignment: Qt.AlignVCenter
            Repeater {
                model: SystemTray.items
                delegate: Image {
                    required property var modelData
                    width: 20
                    height: 20
                    sourceSize { width: 20; height: 20 }
                    source: Quickshell.iconPath(modelData.icon, true)
                    asynchronous: true
                    MouseArea {
                        anchors.fill: parent
                        onClicked: modelData.activate()
                    }
                }
            }
        }

        IconButton {
            glyph: SystemService.wifiOn ? "\uf1eb" : "\uf1eb"
            label: SystemService.wifiOn && SystemService.wifiSsid ? SystemService.wifiSsid : ""
            tint: SystemService.wifiOn ? Theme.fg : Theme.muted
            Layout.alignment: Qt.AlignVCenter
            onClicked: ShellState.show("quick")
        }

        IconButton {
            glyph: SystemService.muted ? "\uf026" : "\uf028"
            Layout.alignment: Qt.AlignVCenter
            onClicked: ShellState.show("quick")
        }

        IconButton {
            glyph: "\uf11c"
            tint: Theme.muted
            Layout.alignment: Qt.AlignVCenter
            onClicked: SystemService.cycleLayout()
        }
    }

    Text {
        id: clockText
        anchors.centerIn: parent
        z: 1
        text: Qt.formatTime(clock.date, "HH:mm")
        color: Theme.fg
        font { family: Theme.fontMono; pixelSize: Theme.sizeBody }
    }

    // Wheel over the volume area changes volume without opening the panel.
    MouseArea {
        anchors { right: parent.right; rightMargin: 60; top: parent.top; bottom: parent.bottom }
        width: 60
        acceptedButtons: Qt.NoButton
        hoverEnabled: true
        onWheel: {
            var step = wheel.angleDelta.y > 0 ? 0.04 : -0.04
            SystemService.setVolume(SystemService.volume + step)
        }
    }
}
