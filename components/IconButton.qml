import QtQuick
import qs.theme

// One icon family (Nerd Font) across the shell. Hover/press/selected states
// are designed here instead of repeated in every panel.
Item {
    id: root
    property string glyph: "\uf013"
    property string label: ""
    property color tint: Theme.fg
    property bool selected: false
    property int size: Theme.sizeBody + 3
    signal clicked()

    width: label ? labelText.implicitWidth + 44 : 30
    height: 30

    // Round at rest, scalloped when selected, boxy while pressed.
    MaterialShape {
        anchors.fill: parent
        stretch: root.label !== ""
        shape: root.label !== "" ? (hover.pressed ? "rounded" : "square")
            : hover.pressed ? "square"
            : root.selected ? "cookie9"
            : hover.containsMouse ? "cookie12" : "circle"
        color: root.selected ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.2)
            : hover.containsMouse ? Qt.rgba(1, 1, 1, 0.09) : "transparent"
    }
    Text {
        id: icon
        anchors.verticalCenter: parent.verticalCenter
        x: 6
        text: root.glyph
        color: root.selected ? Theme.accent : root.tint
        font { family: Theme.fontIcon; pixelSize: root.size }
    }
    Text {
        id: labelText
        anchors.verticalCenter: parent.verticalCenter
        x: icon.x + icon.width + (root.label ? 6 : 0)
        text: root.label
        visible: root.label !== ""
        color: root.tint
        font { family: Theme.fontUi; pixelSize: Theme.sizeBody }
    }
    MouseArea {
        id: hover
        anchors.fill: parent
        hoverEnabled: true
        onClicked: root.clicked()
    }
}
