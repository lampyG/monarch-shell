import QtQuick
import qs.theme

// Compact toolbar button shared by desktop Edit Mode chrome.
Item {
    id: root
    property string glyph: ""
    property string label: ""
    // Spoken name for icon-only buttons (the glyph itself is not readable).
    property string accessibleName: ""
    property bool selected: false
    signal clicked()

    width: label ? labelText.implicitWidth + glyphText.width + 24 : glyphText.width + 12
    height: 30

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

    MaterialShape {
        anchors.fill: parent
        stretch: root.label !== ""
        shape: root.label !== "" ? (hover.pressed ? "rounded" : "square")
            : hover.pressed ? "square"
            : root.selected ? "cookie9" : "circle"
        color: root.selected ? Theme.accentFill
            : hover.containsMouse ? Theme.hoverFill : "transparent"
        borderWidth: root.selected ? 1 : 0
        borderColor: Theme.accentBorder
    }

    Text {
        id: glyphText
        anchors { left: parent.left; leftMargin: 6; verticalCenter: parent.verticalCenter }
        text: root.glyph
        color: root.selected ? Theme.accent : Theme.fg
        font { family: Theme.fontIcon; pixelSize: 14 }
    }

    Text {
        id: labelText
        anchors { left: glyphText.right; leftMargin: root.label ? 6 : 0; verticalCenter: parent.verticalCenter }
        text: root.label
        visible: root.label !== ""
        color: root.selected ? Theme.accent : Theme.fg
        font { family: Theme.fontUi; pixelSize: Theme.sizeSmall }
    }

    MouseArea {
        id: hover
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
