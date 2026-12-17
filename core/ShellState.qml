pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Shared open/close state for all panels, plus compositor-callable IPC.
Singleton {
    id: state
    property bool topOpen: false
    property bool sideOpen: false
    property bool quickOpen: false
    property bool launcherOpen: false
    property bool notificationsOpen: false
    property bool settingsOpen: false

    // The settings window is a standalone app, so opening any panel closes it
    // and opening settings closes the floating panels.
    function show(name) {
        // Panels stay shut while the popup editor is open; settings leaves it.
        if (PopupEditState.editMode) {
            if (name !== "settings") return
            PopupEditState.exit()
        }
        if (name === "settings") closeAll()
        else settingsOpen = false

        if (name === "top") topOpen = true
        else if (name === "side") sideOpen = true
        else if (name === "quick") quickOpen = true
        else if (name === "launcher") launcherOpen = true
        else if (name === "notifications") {
            notificationsPeeking = false
            peekTimer.stop()
            notificationsOpen = true
        }
        else if (name === "settings") settingsOpen = true
    }

    function hide(name) {
        if (name === "top") topOpen = false
        else if (name === "side") sideOpen = false
        else if (name === "quick") quickOpen = false
        else if (name === "launcher") launcherOpen = false
        else if (name === "notifications") notificationsOpen = false
        else if (name === "settings") settingsOpen = false
    }

    function toggle(name) {
        if (PopupEditState.editMode) {
            if (name !== "settings") return
            PopupEditState.exit()
        }
        if (name === "settings") {
            if (settingsOpen) settingsOpen = false
            else show("settings")
            return
        }
        settingsOpen = false
        if (name === "top") topOpen = !topOpen
        else if (name === "side") sideOpen = !sideOpen
        else if (name === "quick") quickOpen = !quickOpen
        else if (name === "launcher") launcherOpen = !launcherOpen
        else if (name === "notifications") {
            notificationsPeeking = false
            peekTimer.stop()
            notificationsOpen = !notificationsOpen
        }
    }

    // Slide the notifications popup out when a notification arrives, then tuck
    // it away again. Skipped while settings or the popup editor are in use, and
    // it never closes a popup the user opened or touched themselves.
    property bool notificationsPeeking: false
    property int peekMs: 6000

    function peekNotifications() {
        if (PopupEditState.editMode || settingsOpen) return
        if (notificationsOpen && !notificationsPeeking) return
        notificationsOpen = true
        notificationsPeeking = true
        peekTimer.restart()
    }

    Timer {
        id: peekTimer
        interval: state.peekMs
        onTriggered: {
            if (state.notificationsPeeking) state.notificationsOpen = false
            state.notificationsPeeking = false
        }
    }

    onNotificationsOpenChanged: {
        // Any manual open/close ends the peek so the timer can't undo it.
        if (!notificationsOpen) { notificationsPeeking = false; peekTimer.stop() }
    }

    function closeAll() {
        topOpen = false
        sideOpen = false
        quickOpen = false
        launcherOpen = false
        notificationsOpen = false
        settingsOpen = false
    }

    IpcHandler {
        target: "monarch-shell"
        function toggleTop() { state.toggle("top") }
        function toggleSide() { state.toggle("side") }
        function toggleQuick() { state.toggle("quick") }
        function toggleLauncher() { state.toggle("launcher") }
        function toggleNotifications() { state.toggle("notifications") }
        function showNotifications() { state.show("notifications") }
        function hideNotifications() { state.hide("notifications") }
        function peekNotifications() { state.peekNotifications() }
        function toggleSettings() { state.toggle("settings") }
        function showSettings() { state.show("settings") }
        function hideSettings() { state.hide("settings") }
        function closeAll() { state.closeAll() }
        function togglePopupEdit() { PopupEditState.toggle() }
        function editPopups() { PopupEditState.enter() }
        function donePopupEdit() { PopupEditState.exit() }
    }
}
