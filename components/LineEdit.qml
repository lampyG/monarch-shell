import QtQuick
import qs.theme

// Single-line text field in the shell's style. Set `password` for secrets.
Rectangle {
    id: root
    property alias text: input.text
    property string placeholder: ""
    property bool password: false
    signal accepted()

    function focusInput() { input.forceActiveFocus() }
    function clear() { input.text = "" }

    implicitHeight: 32
    radius: Theme.radiusS
    color: Theme.idleFill
    border {
        width: input.activeFocus ? Theme.focusRingWidth : 1
        color: input.activeFocus ? Theme.focusRing : Theme.borderSubtle
    }

    TextInput {
        id: input
        anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
        verticalAlignment: TextInput.AlignVCenter
        color: Theme.fg
        clip: true
        selectByMouse: true
        echoMode: root.password ? TextInput.Password : TextInput.Normal
        font { family: Theme.fontUi; pixelSize: Theme.sizeBody }
        Accessible.role: Accessible.EditableText
        Accessible.name: root.placeholder
        onAccepted: root.accepted()
    }

    Text {
        anchors { left: parent.left; leftMargin: 10; verticalCenter: parent.verticalCenter }
        visible: input.text.length === 0
        text: root.placeholder
        color: Theme.muted
        font { family: Theme.fontUi; pixelSize: Theme.sizeBody }
    }
}
