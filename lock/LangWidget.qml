import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.lock
import qs.components

// Shows the current keyboard layout. Click to switch to the next one.
Item {
    id: widget

    property string layout: ""
    readonly property string code: {
        if (layout === "") return "??"
        if (layout.startsWith("English")) return "EN"
        if (layout.startsWith("Ukrainian")) return "UA"
        if (layout.startsWith("Russian")) return "RU"
        return layout.substring(0, 2).toUpperCase()
    }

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

    Process {
        id: query
        running: true
        command: ["hyprctl", "devices", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var keyboards = JSON.parse(this.text).keyboards
                    var main = keyboards.find(k => k.main) || keyboards[0]
                    widget.layout = main.active_keymap
                } catch (e) {
                    widget.layout = ""
                }
            }
        }
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "activelayout") query.running = true
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: Quickshell.execDetached(
            ["hyprctl", "switchxkblayout", "all", "next"])
    }
}
