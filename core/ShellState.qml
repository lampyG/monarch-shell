pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Shared open/close state for all four panels, plus compositor-callable IPC.
Singleton {
    id: state
    property bool topOpen: false
    property bool sideOpen: false
    property bool quickOpen: false
    property bool launcherOpen: false

    function show(name) {
        if (name === "top") topOpen = true
        else if (name === "side") sideOpen = true
        else if (name === "quick") quickOpen = true
        else if (name === "launcher") launcherOpen = true
    }

    function hide(name) {
        if (name === "top") topOpen = false
        else if (name === "side") sideOpen = false
        else if (name === "quick") quickOpen = false
        else if (name === "launcher") launcherOpen = false
    }

    function toggle(name) {
        if (name === "top") topOpen = !topOpen
        else if (name === "side") sideOpen = !sideOpen
        else if (name === "quick") quickOpen = !quickOpen
        else if (name === "launcher") launcherOpen = !launcherOpen
    }

    function closeAll() {
        topOpen = false
        sideOpen = false
        quickOpen = false
        launcherOpen = false
    }

    IpcHandler {
        target: "monarch-shell"
        function toggleTop() { state.toggle("top") }
        function toggleSide() { state.toggle("side") }
        function toggleQuick() { state.toggle("quick") }
        function toggleLauncher() { state.toggle("launcher") }
        function closeAll() { state.closeAll() }
    }
}
