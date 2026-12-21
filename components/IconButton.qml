import QtQuick
import qs.theme

// One icon family (Nerd Font) across the shell. Hover/press/selected states
// are designed here instead of repeated in every panel.
Item {
    id: root
    property string glyph: "\uf013"
    property string label: ""
    // Spoken name for icon-only buttons (the glyph itself is not readable).
    property string accessibleName: ""
    property color tint: Theme.fg
    property bool selected: false
    property int size: Theme.sizeBody + 3
    signal clicked()

    implicitWidth: label ? labelText.implicitWidth + 44 : 30
    implicitHeight: 30

    // Keyboard and assistive-technology access.
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: root.accessibleName !== "" ? root.accessibleName : root.label !== "" ? root.label : "button"
    Accessible.onPressAction: root.clicked()
    Keys.onReturnPressed: root.clicked()
    Keys.onEnterPressed: root.clicked()
    Keys.onSpacePressed: root.clicked()
    Rectangle {
        anchors.fill: parent
        anchors.margins: -2
        radius: height / 2
        color: "transparent"
        visible: root.activeFocus
        border { width: Theme.focusRingWidth; color: Theme.focusRing }
    }

    // Round at rest, scalloped when selected, boxy while pressed.
    MaterialShape {
        anchors.fill: parent
        stretch: root.label !== ""
        shape: root.label !== "" ? (hover.pressed ? "rounded" : "square")
            : hover.pressed ? "square"
            : root.selected ? "cookie9"
            : hover.containsMouse ? "cookie12" : "circle"
        color: root.selected ? Theme.accentFill
            : hover.containsMouse ? Theme.hoverFill : "transparent"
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
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
