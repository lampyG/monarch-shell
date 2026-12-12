import QtQuick
import Quickshell
import qs.lock
import qs.components

// First click asks, second click (within 3 seconds) runs the command.
Item {
    id: button

    property string icon
    property string prompt
    property var command
    property bool armed: false

    width: armed ? label.implicitWidth + 60 : 48
    height: 48

    Behavior on width {
        NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
    }

    Text {
        id: label
        anchors.verticalCenter: parent.verticalCenter
        opacity: button.armed ? 1 : 0
        visible: opacity > 0
        text: button.prompt
        color: Theme.danger
        font { family: Theme.fontUi; pixelSize: Theme.sizeBody; weight: Font.DemiBold }
        Behavior on opacity { NumberAnimation { duration: 180 } }
    }

    Item {
        anchors.right: parent.right
        width: 48
        height: 48

        MaterialShape {
            anchors.fill: parent
            shape: button.armed ? "sunny" : mouse.containsMouse ? "cookie9" : "circle"
            color: button.armed ? Theme.danger : Theme.elevated
            rotation: button.armed ? 45 : 0
            Behavior on rotation {
                NumberAnimation { duration: 350; easing.type: Easing.OutBack }
            }
        }

        Text {
            anchors.centerIn: parent
            text: button.icon
            color: button.armed ? Theme.bg : Theme.fg
            font { family: Theme.fontIcon; pixelSize: 17 }
        }
    }

    Timer {
        interval: 3000
        running: button.armed
        onTriggered: button.armed = false
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            if (!button.armed) {
                button.armed = true
                return
            }
            button.armed = false
            Quickshell.execDetached(button.command)
        }
    }
}
