import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core
import qs.theme
import qs.animations

// Full-screen overlay for editing popups. Each popup appears as a ghost at the
// place it opens; the inspector on the primary monitor edits the selected one.
PanelWindow {
    id: editor
    required property var screenInfo
    required property bool isPrimary

    screen: screenInfo
    anchors { top: true; bottom: true; left: true; right: true }
    visible: PopupEditState.editMode || appear.value > 0.01
    color: "transparent"
    focusable: PopupEditState.editMode

    WlrLayershell.namespace: "monarch-shell-popup-editor"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: PopupEditState.editMode && isPrimary
        ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    WlrLayershell.exclusiveZone: -1

    Fade {
        id: appear
        target: PopupEditState.editMode ? 1 : 0
        duration: Theme.durNormal
    }

    Connections {
        target: PopupEditState
        function onEditModeChanged() {
            if (PopupEditState.editMode)
                Qt.callLater(function() { editorCanvas.forceActiveFocus() })
        }
    }

    Item {
        id: editorCanvas
        anchors.fill: parent
        opacity: appear.value
        focus: true
        Keys.onEscapePressed: OverlayManager.dismiss()

        // Dim the desktop and outline the frame so the popups read as the focus.
        Rectangle {
            anchors.fill: parent
            color: Qt.rgba(Theme.bg.r, Theme.bg.g, Theme.bg.b, 0.58)
        }
        Rectangle {
            anchors.fill: parent
            anchors.margins: Theme.frameThickness
            radius: Theme.frameRounding
            color: "transparent"
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.1)
        }
        MouseArea { anchors.fill: parent }

        // While dragging, light up the edge the popup will dock to.
        Repeater {
            model: ["top", "bottom", "left", "right"]
            delegate: Rectangle {
                required property string modelData
                readonly property bool vertical: modelData === "top" || modelData === "bottom"
                x: modelData === "right" ? editorCanvas.width - width : 0
                y: modelData === "bottom" ? editorCanvas.height - height : 0
                width: vertical ? editorCanvas.width : 6
                height: vertical ? 6 : editorCanvas.height
                color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.8)
                opacity: PopupEditState.dragEdge === modelData ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: Theme.reduceMotion ? 0 : 140 } }
            }
        }

        // Every popup, even disabled ones, so it can be switched back on.
        Repeater {
            model: PopupConfig.registry
            delegate: PopupGhost {
                required property var modelData
                popupId: modelData.id
                canvas: editorCanvas
            }
        }

        PopupInspector {
            id: inspector
            visible: editor.isPrimary
            z: 20
            width: Math.min(680, editorCanvas.width - 32)
            maxHeight: editorCanvas.height - 48
            minX: 0
            minY: 0
            maxX: Math.max(0, editorCanvas.width - width)
            maxY: Math.max(0, editorCanvas.height - height)
            // Starts centred; the header can drag it out of the way.
            Component.onCompleted: {
                x = Math.max(0, (editorCanvas.width - width) / 2)
                y = Math.max(0, (editorCanvas.height - height) / 2)
            }
        }
    }
}
