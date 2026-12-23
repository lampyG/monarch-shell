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
                scale: hover.pressed ? 0.93 : hover.containsMouse ? 1.07 : 1
                Behavior on scale { NumberAnimation { duration: Theme.reduceMotion ? 0 : 180; easing.type: Easing.OutBack } }

                activeFocusOnTab: true
                Accessible.role: Accessible.RadioButton
                Accessible.name: modelData.label
                Accessible.checkable: true
                Accessible.checked: selected
                Accessible.onPressAction: root.picked(modelData.key)
                Keys.onReturnPressed: root.picked(modelData.key)
                Keys.onSpacePressed: root.picked(modelData.key)
                Rectangle {
                    anchors { fill: parent; margins: -2 }
                    radius: height / 2
                    color: "transparent"
                    visible: chip.activeFocus
                    border { width: Theme.focusRingWidth; color: Theme.focusRing }
                }

                MaterialShape {
                    anchors.fill: parent
                    stretch: true
                    shape: hover.pressed ? "square" : "rounded"
                    cornerRadius: 14
                    color: chip.selected ? Theme.accentFill
                        : hover.containsMouse ? Theme.hoverFill : Theme.idleFill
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
