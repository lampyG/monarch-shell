import QtQuick
import qs.lock
import qs.components
import qs.services

// Shows the current keyboard layout. Click to switch to the next one.
// Layout probing and switching live in the shared SystemService, so the lock
// screen no longer spawns its own hyprctl process or listens to raw events.
Item {
    id: widget

    readonly property string code: SystemService.kbCode

    width: 52
    height: 52

    // Each language gets its own shape, so switching is easy to notice.
    MaterialShape {
        anchors.fill: parent
        shape: widget.code === "EN" ? "cookie9"
            : widget.code === "UA" ? "clover"
            : widget.code === "RU" ? "square" : "pentagon"
        color: mouse.containsMouse ? Qt.lighter(Theme.accent, 1.1) : Theme.accent
    }

    Text {
        anchors.centerIn: parent
        text: widget.code
        color: Theme.bg
        font { family: Theme.fontUi; pixelSize: 14; weight: Font.Bold }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: SystemService.cycleLayout()
    }
}
