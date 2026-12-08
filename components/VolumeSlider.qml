import QtQuick
import qs.theme

// Minimal slider: no Qt Quick Controls styling, drag anywhere on the track.
Item {
    id: root
    property real value: 0
    property color accent: Theme.accent
    signal changed(real value)

    height: 26

    Rectangle {
        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
        height: 4
        radius: 2
        color: Qt.rgba(1, 1, 1, 0.12)
    }
    Rectangle {
        anchors { left: parent.left; verticalCenter: parent.verticalCenter }
        width: root.width * Math.max(0, Math.min(1, root.value))
        height: 4
        radius: 2
        color: root.accent
    }
    Rectangle {
        anchors { verticalCenter: parent.verticalCenter }
        x: root.width * Math.max(0, Math.min(1, root.value)) - 5
        width: 10
        height: 10
        radius: 5
        color: root.accent
    }
    MouseArea {
        anchors.fill: parent
        onPressed: update(mouse.x)
        onPositionChanged: if (pressed) update(mouse.x)
        function update(x) {
            var v = Math.max(0, Math.min(1, x / root.width))
            root.value = v
            root.changed(v)
        }
    }
}
