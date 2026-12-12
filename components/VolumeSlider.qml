import QtQuick
import qs.theme

// Minimal slider: no Qt Quick Controls styling, drag anywhere on the track.
// `value` is owned by the caller (bind it to your state); the slider only
// reports user input through `moved`, so the binding is never overwritten.
Item {
    id: root
    property real value: 0
    property color accent: Theme.accent
    signal moved(real value)

    height: 26

    // While dragging, follow the pointer immediately instead of waiting for
    // the owner to round-trip the value.
    property real dragValue: 0
    readonly property real shown: Math.max(0, Math.min(1, area.pressed ? root.dragValue : root.value))

    Rectangle {
        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
        height: 4
        radius: 2
        color: Qt.rgba(1, 1, 1, 0.12)
    }
    Rectangle {
        anchors { left: parent.left; verticalCenter: parent.verticalCenter }
        width: root.width * root.shown
        height: 4
        radius: 2
        color: root.accent
    }
    // The handle is a cookie that turns as you drag.
    MaterialShape {
        anchors { verticalCenter: parent.verticalCenter }
        x: root.width * root.shown - width / 2
        width: area.pressed ? 20 : 16
        height: width
        shape: area.pressed ? "flower" : "cookie9"
        color: root.accent
        rotation: root.shown * 360
        Behavior on width { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
    }
    MouseArea {
        id: area
        anchors.fill: parent
        preventStealing: true
        cursorShape: Qt.PointingHandCursor
        onPressed: function(mouse) { area.update(mouse.x) }
        onPositionChanged: function(mouse) { if (area.pressed) area.update(mouse.x) }
        function update(x) {
            var v = root.width > 0 ? Math.max(0, Math.min(1, x / root.width)) : 0
            root.dragValue = v
            root.moved(v)
        }
    }
}
