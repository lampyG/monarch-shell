import QtQuick
import qs.theme

// A wrapping row of pick-one chips. `options` is a list of { key, label };
// `current` is the selected key. Emits picked(key) on click.
Item {
    id: root
    property var options: []
    property string current: ""
    signal picked(string key)

    implicitHeight: flow.implicitHeight
    implicitWidth: flow.implicitWidth

    Flow {
        id: flow
        width: root.width
        spacing: Theme.unit

        Repeater {
            model: root.options
            delegate: Item {
                id: chip
                required property var modelData
                readonly property bool selected: modelData.key === root.current
                width: chipText.implicitWidth + 24
                height: 28

                MaterialShape {
                    anchors.fill: parent
                    stretch: true
                    shape: hover.pressed ? "square" : "rounded"
                    cornerRadius: 14
                    color: chip.selected ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.2)
                        : hover.containsMouse ? Qt.rgba(1, 1, 1, 0.09) : Qt.rgba(1, 1, 1, 0.04)
                    borderWidth: chip.selected ? 1 : 0
                    borderColor: Theme.accent
                }
                Text {
                    id: chipText
                    anchors.centerIn: parent
                    text: chip.modelData.label
                    color: chip.selected ? Theme.accent : Theme.fg
                    font { family: Theme.fontUi; pixelSize: Theme.sizeSmall + 1 }
                }
                MouseArea {
                    id: hover
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.picked(chip.modelData.key)
                }
            }
        }
    }
}
