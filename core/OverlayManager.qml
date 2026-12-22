pragma Singleton
import QtQuick
import Quickshell

// One place that knows which modal/floating surface is on top and how to
// dismiss it. Escape, outside-click and IPC calls all go through `dismiss()`
// instead of deciding locally in every module.
Singleton {
    id: manager

    // Highest priority first: modal editors, then standalone windows, then
    // floating panels, then the transient toast.
    readonly property string activeOverlay: {
        if (DesktopWidgetState.editMode) return "widget-editor"
        if (PopupEditState.editMode) return "popup-editor"
        if (ShellState.settingsOpen) return "settings"
        if (ShellState.overviewOpen) return "overview"
        if (ShellState.notificationsOpen) return "notifications"
        if (ShellState.launcherOpen) return "launcher"
        if (ShellState.quickOpen) return "quick"
        if (ShellState.sideOpen) return "side"
        if (ShellState.dashboardOpen) return "dashboard"
        if (ShellState.topOpen) return "top"
        if (ShellState.toastVisible) return "toast"
        return ""
    }

    readonly property bool active: activeOverlay !== ""

    function dismiss() {
        switch (manager.activeOverlay) {
        case "widget-editor":
            if (DesktopWidgetState.browserOpen) DesktopWidgetState.browserOpen = false
            else if (DesktopWidgetState.themeOpen) DesktopWidgetState.themeOpen = false
            else DesktopWidgetState.cancelEdit()
            return true
        case "popup-editor":
            PopupEditState.exit()
            return true
        case "settings":
            ShellState.hide("settings")
            return true
        case "dashboard":
            ShellState.hide("dashboard")
            ShellState.collapseRequested()
            return true
        case "toast":
            ShellState.hideToast()
            return true
        case "overview":
        case "notifications":
        case "launcher":
        case "quick":
        case "side":
        case "top":
            ShellState.hide(manager.activeOverlay)
            return true
        default:
            return false
        }
    }

    function closeAll() {
        ShellState.closeAll()
        if (PopupEditState.editMode) PopupEditState.exit()
        if (DesktopWidgetState.editMode) DesktopWidgetState.cancelEdit()
    }
}
