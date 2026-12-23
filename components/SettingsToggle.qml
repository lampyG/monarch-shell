import QtQuick
import QtQuick.Layouts
import qs.theme
import qs.components

// A labelled settings row with a pill switch. Used by the standalone
// Settings window so every toggle shares the same hit area and motion.
Item {
    id: root
    property string label: ""
    property string detail: ""
    property bool checked: false
    property bool enabled: true
    signal toggled()

    implicitHeight: root.detail !== "" ? 56 : 44
    opacity: root.enabled ? 1 : 0.5

    activeFocusOnTab: root.enabled
    Accessible.role: Accessible.CheckBox
    Accessible.name: root.label
    Accessible.description: root.detail
    Accessible.checkable: true
    Accessible.checked: root.checked
    Accessible.onToggleAction: root.toggled()
    Keys.onReturnPressed: if (root.enabled) root.toggled()
    Keys.onSpacePressed: if (root.enabled) root.toggled()
    Rectangle {
        anchors { fill: toggleBox; margins: -3 }
        radius: height / 2
        color: "transparent"
        visible: root.activeFocus
        border { width: Theme.focusRingWidth; color: Theme.focusRing }
    }

    ColumnLayout {
        anchors {
            left: parent.left
            right: toggleBox.left
            rightMargin: Theme.unit * 3
            verticalCenter: parent.verticalCenter
        }
        spacing: 0

        Text {
            text: root.label
            color: Theme.fg
            font { family: Theme.fontUi; pixelSize: Theme.sizeBody }
            elide: Text.ElideRight
            Layout.fillWidth: true
        }
        Text {
            text: root.detail
            visible: root.detail !== ""
            color: Theme.muted
            font { family: Theme.fontUi; pixelSize: Theme.sizeSmall }
            elide: Text.ElideRight
            Layout.fillWidth: true
        }
    }

    Item {
        id: toggleBox
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        width: 46
        height: 26

        MaterialShape {
            anchors.fill: parent
            stretch: true
            shape: "rounded"
            cornerRadius: height / 2
            color: root.checked
                ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.55)
                : Qt.rgba(1, 1, 1, 0.12)
        }
        MaterialShape {
            anchors.verticalCenter: parent.verticalCenter
            x: root.checked ? 24 : 2
            width: 22
            height: 22
            shape: root.checked ? "cookie9" : "circle"
            color: root.checked ? Theme.accent : Theme.muted
            rotation: root.checked && Theme.materialShapes ? 180 : 0
            Behavior on rotation { NumberAnimation { duration: Theme.reduceMotion ? 0 : 300; easing.type: Easing.OutBack } }
            Behavior on x {
                NumberAnimation {
                    duration: Theme.reduceMotion ? 0 : 260
                    easing.type: Easing.OutBack
                }
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        enabled: root.enabled
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled()
    }
}
