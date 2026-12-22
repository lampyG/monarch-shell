pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland

// One shared view of compositor focus. Replaces the independent
// Hyprland.focusedMonitor / activeToplevel / monitorFor reads that were
// previously scattered across modules and services.
//
// Windows that should appear on a single monitor use `isFocused(screen)`.
// When Hyprland reports no focus (e.g. during startup or without a compositor
// connection) the primary monitor is used, so a window never appears on every
// monitor at once.
Singleton {
    id: focus

    readonly property var focusedMonitor: Hyprland.focusedMonitor
    readonly property string focusedMonitorName: Hyprland.focusedMonitor
        ? Hyprland.focusedMonitor.name : ""
    readonly property bool hasFocus: focusedMonitor !== null && focusedMonitor !== undefined

    readonly property string primaryMonitorName: Quickshell.screens.length > 0
        ? Quickshell.screens[0].name : ""
    readonly property string targetMonitorName: hasFocus ? focusedMonitorName : primaryMonitorName

    function isFocused(screen) {
        if (!screen) return false
        return targetMonitorName !== "" && targetMonitorName === screen.name
    }

    function isPrimary(screen) {
        return Quickshell.screens.length > 0 && screen === Quickshell.screens[0]
    }

    // Per-monitor workspace, used by each top bar for its own screen.
    function workspaceFor(screen) {
        var m = Hyprland.monitorFor(screen)
        return m && m.activeWorkspace ? m.activeWorkspace.id : -1
    }

    readonly property var activeToplevel: Hyprland.activeToplevel
    readonly property string activeTitle: Hyprland.activeToplevel
        ? Hyprland.activeToplevel.title : ""
    readonly property var workspaces: Hyprland.workspaces

    // Lua-config Hyprland (0.55+) first, then the classic dispatcher.
    function activateWorkspace(id) {
        var n = parseInt(id)
        if (isNaN(n)) return
        Quickshell.execDetached(["sh", "-c", 'hyprctl dispatch "$1" || hyprctl dispatch "$2"',
                                 "sh", "hl.dsp.focus({ workspace = " + n + " })", "workspace " + n])
    }
}
