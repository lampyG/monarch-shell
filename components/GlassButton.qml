import QtQuick
import qs.theme

GlassSurface {
    id: root

    property string text: "Button"
    property alias font: label.font
    signal clicked()

    implicitWidth: Math.max(120, label.implicitWidth + 48)
    implicitHeight: 52
    cornerRadius: height / 2
    edgeWidth: 18
    refraction: 14
    blurRadius: 3
    hoverAmount: mouse.containsMouse ? 1 : 0
    pressedAmount: mouse.pressed ? 1 : 0
    scale: mouse.pressed ? 0.96 : (mouse.containsMouse ? 1.03 : 1.0)
    tint: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.12)

    Behavior on hoverAmount { NumberAnimation { duration: Theme.reduceMotion ? 0 : 140 } }
    Behavior on pressedAmount { NumberAnimation { duration: Theme.reduceMotion ? 0 : 90 } }
    Behavior on scale {
        NumberAnimation { duration: Theme.reduceMotion ? 0 : 140; easing.type: Easing.OutCubic }
    }

    Text {
        id: label
        anchors.centerIn: parent
        text: root.text
        color: Theme.fg
        font.pixelSize: 16
        font.weight: Font.Medium
        style: Text.Outline
        styleColor: Qt.rgba(0, 0, 0, 0.25)
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
