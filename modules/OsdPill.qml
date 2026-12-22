import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.services
import qs.theme

// Pill at the bottom of the focused monitor showing volume or brightness.
PanelWindow {
    id: pill
    required property var screenInfo
    readonly property bool sound: OsdService.kind === "volume"
    readonly property bool missing: !sound && !OsdService.hasBacklight
    readonly property real level: sound ? (SystemService.muted ? 0 : SystemService.volume)
        : PowerService.brightness

    screen: screenInfo
    visible: OsdService.shown && Hyprland.focusedMonitor !== null
        && Hyprland.focusedMonitor.name === screenInfo.name
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors.bottom: true
    margins.bottom: 64
    implicitWidth: 300
    implicitHeight: 48
    mask: Region {}
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "monarch-osd"

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: "#ee101014"
        border { width: 1; color: Theme.accent }

        Text {
            id: icon
            anchors { left: parent.left; leftMargin: 18; verticalCenter: parent.verticalCenter }
            width: 24
            text: !pill.sound ? "\uf185" : pill.level > 0 ? "\uf028" : "\uf026"
            color: Theme.accent
            font { family: Theme.fontIcon; pixelSize: 18 }
        }

        Rectangle {
            anchors { left: icon.right; leftMargin: 10; right: value.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
            height: 8
            radius: 4
            color: "#33ffffff"

            Rectangle {
                width: pill.missing ? 0 : parent.width * Math.max(0, Math.min(1, pill.level))
                height: parent.height
                radius: 4
                color: Theme.accent
                Behavior on width { NumberAnimation { duration: 100 } }
            }
        }

        Text {
            id: value
            anchors { right: parent.right; rightMargin: 18; verticalCenter: parent.verticalCenter }
            width: 40
            horizontalAlignment: Text.AlignRight
            text: pill.missing ? "N/A" : Math.round(pill.level * 100) + "%"
            color: "white"
            font { family: Theme.fontUi; pixelSize: 13 }
        }
    }
}
