import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.theme
import qs.components
import qs.core
import qs.services
import qs.animations

// Content of the docked top surface: workspaces, title, tray, Wi-Fi,
// volume, keyboard layout; clock is centered.
Item {
    id: bar
    required property var screen
    property var barWindow: null
    property bool reveal: false
    anchors.fill: parent

    SystemClock { id: clock; precision: SystemClock.Minutes }
    readonly property int activeWorkspace: FocusState.workspaceFor(bar.screen)
    readonly property string title: FocusState.activeTitle

    // Width the clock takes from the middle of the bar (0 when it is hidden).
    readonly property real clockW: clockText.visible ? clockText.width : 0

    readonly property var numerals: ["一", "二", "三", "四", "五", "六", "七", "八", "九"]

    // LEFT — launcher, workspaces, focused window.
    RowLayout {
        id: leftRow
        property real riseY: 0
        transform: Translate { y: leftRow.riseY }
        x: Theme.unit
        y: Theme.unit
        width: Math.max(0, (bar.width - bar.clockW) / 2 - Theme.unit * 2)
        height: Math.max(0, bar.height - Theme.unit * 2)
        spacing: Theme.unit

        IconButton {
            visible: PopupConfig.blockOn("top", "launcher")
            glyph: "\uf013"
            tint: Theme.muted
            Layout.alignment: Qt.AlignVCenter
            onClicked: ShellState.show("launcher")
        }

        Row {
            visible: PopupConfig.blockOn("top", "workspaces")
            spacing: 2
            Layout.alignment: Qt.AlignVCenter
            Repeater {
                model: FocusState.workspaces
                delegate: Item {
                    id: workspace
                    required property var modelData
                    readonly property bool current: modelData.id === bar.activeWorkspace
                    visible: modelData.id > 0 && modelData.id <= 9
                    width: 26
                    height: 26
                    MaterialShape {
                        anchors.fill: parent
                        shape: workspace.current ? "cookie9" : "circle"
                        color: workspace.current
                            ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.24)
                            : "transparent"
                    }
                    Text {
                        anchors.centerIn: parent
                        text: bar.numerals[Math.min(8, Math.max(0, modelData.id - 1))]
                        color: modelData.id === bar.activeWorkspace ? Theme.accent : Theme.muted
                        font { family: Theme.fontUi; pixelSize: Theme.sizeBody }
                    }
                    MouseArea {
                        anchors.fill: parent
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onClicked: function(m) {
                            if (m.button === Qt.RightButton) ShellState.toggle("overview")
                            else FocusState.activateWorkspace(modelData.id)
                        }
                    }
                }
            }
        }

        Item { width: Theme.unit; Layout.alignment: Qt.AlignVCenter }

        Text {
            id: titleText
            visible: PopupConfig.blockOn("top", "title")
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
        property real riseY: 0
        transform: Translate { y: rightRow.riseY }
        x: (bar.width + bar.clockW) / 2 + Theme.unit
        y: Theme.unit
        width: Math.max(0, bar.width - (bar.width + bar.clockW) / 2 - Theme.unit * 2)
        height: Math.max(0, bar.height - Theme.unit * 2)
        spacing: Theme.unit

        Item { Layout.fillWidth: true }

        // Recording indicator: pulsing dot + timer; click to stop. While slurp
        // is picking a region it shows a steady accent dot + "select region".
        // The wrapper is an Item so the inner Row can centre its own children
        // and the MouseArea can cover the whole indicator.
        Item {
            visible: RecorderService.selecting || RecorderService.recording
            Layout.alignment: Qt.AlignVCenter
            width: recRow.implicitWidth
            height: recRow.implicitHeight

            Row {
                id: recRow
                anchors.centerIn: parent
                spacing: 6
                Rectangle {
                    id: recDot
                    width: 8; height: 8; radius: 4
                    y: (parent.height - height) / 2
                    color: RecorderService.recording ? "#ff5555" : Theme.accent
                    SequentialAnimation on opacity {
                        running: RecorderService.recording
                        loops: Animation.Infinite
                        NumberAnimation { to: 0.25; duration: 600 }
                        NumberAnimation { to: 1.0; duration: 600 }
                        onRunningChanged: { if (!running) recDot.opacity = 1 }
                    }
                }
                Text {
                    y: (parent.height - height) / 2
                    text: RecorderService.selecting ? "select region" : RecorderService.elapsedText
                    color: Theme.fg
                    font { family: Theme.fontMono; pixelSize: Theme.sizeSmall }
                }
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: RecorderService.stop()
            }
        }

        // Status-notifier tray.
        Tray {
            visible: PopupConfig.blockOn("top", "tray")
            Layout.alignment: Qt.AlignVCenter
            barWindow: bar.barWindow
        }

        IconButton {
            visible: PopupConfig.blockOn("top", "battery") && SystemService.batteryAvailable
            glyph: SystemService.batteryGlyph
            label: SystemService.batteryPercent + "%"
            tint: SystemService.batteryPercent <= 15 && !SystemService.batteryCharging
                ? Theme.danger : Theme.fg
            Layout.alignment: Qt.AlignVCenter
            onClicked: ShellState.show("quick")
        }

        IconButton {
            visible: PopupConfig.blockOn("top", "wifi")
            glyph: "\uf1eb"
            label: SystemService.wifiOn && SystemService.wifiSsid ? SystemService.wifiSsid : ""
            tint: SystemService.wifiOn ? Theme.fg : Theme.muted
            Layout.alignment: Qt.AlignVCenter
            onClicked: ShellState.show("quick")
        }

        IconButton {
            visible: PopupConfig.blockOn("top", "volume")
            glyph: SystemService.muted ? "\uf026" : "\uf028"
            Layout.alignment: Qt.AlignVCenter
            onClicked: ShellState.show("quick")

            // Scrolling over the volume icon adjusts volume without opening the panel.
            WheelHandler {
                acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                onWheel: function(event) {
                    var step = event.angleDelta.y > 0 ? 0.04 : -0.04
                    SystemService.setVolume(SystemService.volume + step)
                }
            }
        }

        // Layout badge: each language gets its own shape so a switch is obvious.
        Item {
            visible: PopupConfig.blockOn("top", "layout")
            Layout.alignment: Qt.AlignVCenter
            width: 30
            height: 30
            MaterialShape {
                anchors.fill: parent
                shape: SystemService.kbCode === "EN" ? "cookie9"
                    : SystemService.kbCode === "UA" ? "clover"
                    : SystemService.kbCode === "RU" ? "square"
                    : "pentagon"
                color: layoutMouse.containsMouse ? Theme.accent : Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.75)
            }
            Text {
                anchors.centerIn: parent
                text: SystemService.kbCode
                color: Theme.bg
                font { family: Theme.fontUi; pixelSize: 11; weight: Font.Bold }
            }
            MouseArea {
                id: layoutMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: SystemService.cycleLayout()
            }
        }
    }

    // Highlight behind the clock: it is the button that opens the dashboard.
    Rectangle {
        visible: clockText.visible
        opacity: clockText.opacity
        x: clockText.x - Theme.unit * 3
        y: clockText.y - Theme.unit
        width: clockText.width + Theme.unit * 6
        height: clockText.height + Theme.unit * 2
        radius: height / 2
        color: ShellState.dashboardOpen ? Theme.accentFill
            : clockMouse.containsMouse ? Theme.hoverFill : "transparent"
        Behavior on color { ColorAnimation { duration: Theme.reduceMotion ? 0 : Theme.durFast } }
    }

    Text {
        id: clockText
        property real riseY: 0
        transform: Translate { y: clockText.riseY }
        visible: PopupConfig.blockOn("top", "clock")
        anchors.centerIn: parent
        z: 1
        text: Qt.formatTime(clock.date, "HH:mm")
        color: Theme.fg
        font { family: Theme.fontMono; pixelSize: Theme.sizeBody }
    }

    MouseArea {
        id: clockMouse
        visible: clockText.visible
        x: clockText.x - Theme.unit * 3
        y: clockText.y - Theme.unit
        width: clockText.width + Theme.unit * 6
        height: clockText.height + Theme.unit * 2
        z: 2
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: ShellState.toggle("dashboard")
    }

    StaggeredReveal {
        trigger: bar.reveal
        targets: [leftRow, clockText, rightRow]
    }
}
