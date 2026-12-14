pragma Singleton
import QtQuick
import Quickshell

// Whether the popup editor is open and which popup it is editing.
Singleton {
    id: state
    property bool editMode: false
    property string selectedId: "top"
    // Edge currently targeted while a popup is being dragged ("" otherwise).
    property string dragEdge: ""

    function enter() {
        if (editMode) return
        ShellState.closeAll()
        if (DesktopWidgetState.editMode) DesktopWidgetState.saveEdit()
        dragEdge = ""
        editMode = true
    }

    function exit() {
        editMode = false
        dragEdge = ""
    }

    function toggle() {
        if (editMode) exit()
        else enter()
    }

    function select(id) {
        if (PopupConfig.def(id)) selectedId = id
    }
}
