import QtQuick
import qs.theme

// Generic rounded container with a quiet specular top edge.
Item {
    id: root
    property color fill: Qt.rgba(Theme.bg.r, Theme.bg.g, Theme.bg.b, 0.55)
    property real radius: Theme.radiusM
    default property alias content: inner.data

    Rectangle {
        anchors.fill: parent
        radius: root.radius
        color: root.fill
        border.width: 1
        border.color: Theme.borderSubtle
    }
    Rectangle {
        anchors { top: parent.top; left: parent.left; right: parent.right
                  topMargin: 1; leftMargin: root.radius * 0.6; rightMargin: root.radius * 0.6 }
        height: 1
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: "transparent" }
            GradientStop { position: 0.5; color: Qt.rgba(1, 1, 1, 0.18) }
            GradientStop { position: 1; color: "transparent" }
        }
    }
    Item { id: inner; anchors.fill: parent }
}
