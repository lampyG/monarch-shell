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
    // Dashboard: the top bar grows into it, or it hangs from a stretched bar.
    property bool dashboardOpen: false
    // Escape on the dashboard: also fold away a bar that was only hover-opened.
    signal collapseRequested()
    property bool settingsOpen: false
    property bool overviewOpen: false
    property string overviewMonitor: ""   // monitor that had focus when the overview opened
    property int settingsSection: 0   // set before show("settings") to jump to a page

    // Page shown inside the quick access popup instead of its default blocks:
    // "" (default), "wifi", "bluetooth", "clipboard", "power" or "sound".
    // Every plain open of quick access starts on the default page.
    property string quickPage: ""
    readonly property var quickPages: ["wifi", "bluetooth", "clipboard", "power", "sound"]
    onQuickOpenChanged: if (quickOpen) quickPage = ""

    // Open quick access straight on one of its pages.
    function showQuickPage(page) {
        if (quickPages.indexOf(page) < 0 || state.editing) return
        show("quick")
        quickPage = page
    }

    // Same key twice closes the popup; a different key swaps the page.
    function toggleQuickPage(page) {
        if (quickOpen && quickPage === page) hide("quick")
        else showQuickPage(page)
    }

    // One view of modal editing, shared by the popup and widget editors.
    readonly property bool editing: PopupEditState.editMode || DesktopWidgetState.editMode

    function exitEditors() {
        if (PopupEditState.editMode) PopupEditState.exit()
        if (DesktopWidgetState.editMode) DesktopWidgetState.saveEdit()
    }

    // The settings window is a standalone app, so opening any panel closes it
    // and opening settings closes the floating panels.
    function show(name) {
        // Panels stay shut while any editor is open; settings leaves them.
        if (state.editing) {
            if (name !== "settings") return
            state.exitEditors()
        }
        if (name === "settings") closeAll()
        else if (name === "overview") { closeAll(); overviewMonitor = FocusState.targetMonitorName }
        else { settingsOpen = false; overviewOpen = false }

        if (name === "top") topOpen = true
        else if (name === "dashboard") dashboardOpen = true
        else if (name === "side") sideOpen = true
        else if (name === "quick") quickOpen = true
        else if (name === "launcher") launcherOpen = true
        else if (name === "notifications") notificationsOpen = true
        else if (name === "settings") settingsOpen = true
        else if (name === "overview") overviewOpen = true
    }

    function hide(name) {
        if (name === "top") topOpen = false
        else if (name === "dashboard") dashboardOpen = false
        else if (name === "side") sideOpen = false
        else if (name === "quick") quickOpen = false
        else if (name === "launcher") launcherOpen = false
        else if (name === "notifications") notificationsOpen = false
        else if (name === "settings") settingsOpen = false
        else if (name === "overview") overviewOpen = false
    }

    function toggle(name) {
        if (state.editing) {
            if (name !== "settings") return
            state.exitEditors()
        }
        if (name === "settings") {
            if (settingsOpen) settingsOpen = false
            else show("settings")
            return
        }
        if (name === "overview") {
            if (overviewOpen) overviewOpen = false; else show("overview")
            return
        }
        settingsOpen = false
        overviewOpen = false
        if (name === "top") topOpen = !topOpen
        else if (name === "dashboard") dashboardOpen = !dashboardOpen
        else if (name === "side") sideOpen = !sideOpen
        else if (name === "quick") quickOpen = !quickOpen
        else if (name === "launcher") launcherOpen = !launcherOpen
        else if (name === "notifications") notificationsOpen = !notificationsOpen
    }

    // A small toast banner shows the newest notification on the primary
    // monitor for a few seconds, then hides itself. The full notification
    // centre is separate and stays available over IPC / the keybind.
    property var toastNotification: null
    property bool toastVisible: false
    property int toastMs: 5000

    function showToast(notification) {
        if (PopupEditState.editMode || settingsOpen) return
        toastNotification = notification
        toastVisible = true
        toastTimer.restart()
    }

    function hideToast() {
        toastVisible = false
        toastTimer.stop()
    }

    Timer {
        id: toastTimer
        interval: state.toastMs
        onTriggered: state.toastVisible = false
    }

    function closeAll() {
        topOpen = false
        dashboardOpen = false
        sideOpen = false
        quickOpen = false
        launcherOpen = false
        notificationsOpen = false
        settingsOpen = false
        overviewOpen = false
        hideToast()
    }

    IpcHandler {
        target: "monarch-shell"
        function toggleTop() { state.toggle("top") }
        function toggleDashboard() { state.toggle("dashboard") }
        function showDashboard() { state.show("dashboard") }
        function hideDashboard() { state.hide("dashboard") }
        function toggleSide() { state.toggle("side") }
        function toggleQuick() { state.toggle("quick") }
        function toggleWifi() { state.toggleQuickPage("wifi") }
        function toggleBluetooth() { state.toggleQuickPage("bluetooth") }
        function toggleClipboard() { state.toggleQuickPage("clipboard") }
        function togglePower() { state.toggleQuickPage("power") }
        function toggleSound() { state.toggleQuickPage("sound") }
        function showWifi() { state.showQuickPage("wifi") }
        function showBluetooth() { state.showQuickPage("bluetooth") }
        function showClipboard() { state.showQuickPage("clipboard") }
        function showPower() { state.showQuickPage("power") }
        function showSound() { state.showQuickPage("sound") }
        function toggleLauncher() { state.toggle("launcher") }
        function toggleNotifications() { state.toggle("notifications") }
        function showNotifications() { state.show("notifications") }
        function hideNotifications() { state.hide("notifications") }
        function toggleOverview() { state.toggle("overview") }
        function showOverview() { state.show("overview") }
        function hideOverview() { state.hide("overview") }
        function toggleSettings() { state.toggle("settings") }
        function showSettings() { state.show("settings") }
        function hideSettings() { state.hide("settings") }
        function closeAll() { state.closeAll() }
        function dismiss() { OverlayManager.dismiss() }
        function closeAllOverlays() { OverlayManager.closeAll() }
        function togglePopupEdit() { PopupEditState.toggle() }
        function editPopups() { PopupEditState.enter() }
        function donePopupEdit() { PopupEditState.exit() }
    }
}
