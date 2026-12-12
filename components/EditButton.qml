import QtQuick
import qs.theme

// Compact toolbar button shared by desktop Edit Mode chrome.
Item {
    id: root
    property string glyph: ""
    property string label: ""
    property bool selected: false
    signal clicked()

    width: label ? labelText.implicitWidth + glyphText.width + 24 : glyphText.width + 12
    height: 30

    MaterialShape {
        anchors.fill: parent
        stretch: root.label !== ""
        shape: root.label !== "" ? (hover.pressed ? "rounded" : "square")
            : hover.pressed ? "square"
            : root.selected ? "cookie9" : "circle"
        color: root.selected
            ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.24)
            : hover.containsMouse ? Qt.rgba(1, 1, 1, 0.08) : "transparent"
        borderWidth: root.selected ? 1 : 0
        borderColor: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.4)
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
        onClicked: root.clicked()
    }
}
