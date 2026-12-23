import QtQuick
import qs.components
import qs.core
import qs.services
import qs.theme

// Quick controls: Wi-Fi on/off, volume and keyboard layout.
// Clicks only reach it on the desktop layer (raised widgets are click-through).
Item {
    id: widget
    property bool editMode: false
    property string instanceId: ""

    // Bumpy and round backgrounds leave less room near the edges.
    readonly property bool shaped: DesktopWidgetState.backgroundVisible(instanceId)
        && DesktopWidgetState.shapeFor(instanceId) !== "rounded"
    // Drawn at one size, then scaled to whatever the widget is resized to.
    readonly property real fit: Math.min(width / 195, height / 100) * (shaped ? 0.95 : 1)

    // A round icon button with a line of text or a control beside it.
    component Row_: Item {
        id: row
        property string glyph: ""
        property bool active: true
        property bool enabledButton: true
        signal pressed()

        width: parent.width
        height: 28

        Rectangle {
            width: 28
            height: 28
            radius: 14
            color: row.active ? Theme.accentFill : Theme.idleFill
            border { width: 1; color: row.active ? Theme.accentBorder : Theme.borderSubtle }
            Rectangle {
                anchors.fill: parent
                radius: parent.radius
                color: area.pressed ? Theme.pressedFill : area.containsMouse ? Theme.hoverFill : "transparent"
            }
            CenteredGlyph {
                anchors.fill: parent
                glyph: row.glyph
                color: row.active ? Theme.accent : Theme.muted
                size: 14
            }
            MouseArea {
                id: area
                anchors.fill: parent
                enabled: row.enabledButton
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: row.pressed()
            }
        }
    }

    component Label: Text {
        anchors { left: parent.left; leftMargin: 36; right: parent.right; verticalCenter: parent.verticalCenter }
        color: Theme.fg
        elide: Text.ElideRight
        textFormat: Text.PlainText
        font { family: Theme.fontUi; pixelSize: Theme.sizeBody }
    }

    Column {
        anchors.centerIn: parent
        width: 184
        spacing: 6
        scale: widget.fit

        Row_ {
            glyph: "\uf1eb"
            active: SystemService.wifiAvailable && SystemService.wifiOn
            enabledButton: SystemService.wifiAvailable
            onPressed: SystemService.toggleWifi()
            Label {
                text: !SystemService.wifiAvailable ? "Wi-Fi unavailable"
                    : !SystemService.wifiOn ? "Wi-Fi off"
                    : SystemService.wifiSsid || "Not connected"
                color: SystemService.wifiOn ? Theme.fg : Theme.muted
            }
        }

        Row_ {
            glyph: SystemService.muted ? "\uf026" : "\uf028"
            active: !SystemService.muted
            onPressed: SystemService.toggleMute()

            VolumeSlider {
                anchors { left: parent.left; leftMargin: 30; right: percent.left; verticalCenter: parent.verticalCenter }
                value: SystemService.muted ? 0 : SystemService.volume
                onMoved: function(v) { SystemService.setVolume(v) }
            }
            Text {
                id: percent
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                width: 34
                horizontalAlignment: Text.AlignRight
                text: Math.round(SystemService.volume * 100) + "%"
                color: Theme.muted
                font { family: Theme.fontMono; pixelSize: Theme.sizeSmall }
            }
            WheelHandler {
                acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                onWheel: function(event) {
                    if (event.angleDelta.y !== 0)
                        SystemService.setVolume(SystemService.volume + (event.angleDelta.y > 0 ? 0.05 : -0.05))
                }
            }
        }

        Row_ {
            glyph: "\uf11c"
            enabledButton: SystemService.layoutAvailable
            active: SystemService.layoutAvailable
            onPressed: SystemService.cycleLayout()
            Label { text: SystemService.kbLayout || SystemService.kbCode }
        }
    }
}
