pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.core
import "../core/OverviewLayout.js" as L

// Workspace/window access for the overview. State is read straight from
// Quickshell's Hyprland objects (workspaces, their toplevels, monitors), which
// Quickshell keeps in sync from the compositor's event socket; this service
// only adds a debounced refresh of window geometry while the overview is open.
// Actions use the same `Hyprland.dispatch` path as FocusState.
Singleton {
    id: root
    readonly property bool open: ShellState.overviewOpen
    property string lastError: ""

    function isSpecial(ws) {
        return !!ws && (ws.id < 0 || String(ws.name).indexOf("special:") === 0)
    }

    // Workspaces to show on `screen`: regular ones by id, then special ones.
    // mode "all" keeps only that monitor's workspaces; "focused" lists them all.
    function workspaces(screen, mode) {
        var vals = Hyprland.workspaces ? Hyprland.workspaces.values : [], out = []
        for (var i = 0; i < vals.length; i++) {
            var ws = vals[i]
            if (!ws) continue
            if (mode === "all" && screen && ws.monitor && ws.monitor.name !== screen.name) continue
            out.push(ws)
        }
        out.sort(function (a, b) {
            var sa = isSpecial(a), sb = isSpecial(b)
            if (sa !== sb) return sa ? 1 : -1
            return Math.abs(a.id) - Math.abs(b.id)
        })
        return out
    }

    function windows(ws) {
        var v = ws && ws.toplevels ? ws.toplevels.values : [], out = []
        for (var i = 0; i < v.length; i++) {
            var o = v[i] ? v[i].lastIpcObject : null
            if (o && (o.mapped === false || o.hidden === true)) continue
            out.push(v[i])
        }
        return out
    }

    // Is this workspace the one currently shown on its monitor?
    function isActive(ws) {
        if (!ws) return false
        if (!isSpecial(ws)) return ws.active
        var m = ws.monitor ? ws.monitor.lastIpcObject : null
        return !!(m && m.specialWorkspace && m.specialWorkspace.id === ws.id)
    }

    function monitorSize(ws) { return ws && ws.monitor ? L.logicalSize(ws.monitor.lastIpcObject) : null }
    function aspect(ws) { var m = monitorSize(ws); return m ? m.w / m.h : 16 / 9 }
    function rect(t, ws) {
        var o = t ? t.lastIpcObject : null
        return o ? L.fraction(o.at, o.size, monitorSize(ws)) : null
    }

    function address(t) {
        var a = String(t.address || "")
        return a.indexOf("0x") === 0 ? a : "0x" + a
    }

    function iconFor(t) {
        var o = t ? t.lastIpcObject : null
        var cls = o && (o.class || o.initialClass) ? (o.class || o.initialClass) : ""
        var e = cls ? DesktopEntries.heuristicLookup(cls) : null
        var name = e && e.icon ? e.icon : cls.toLowerCase()
        return Quickshell.iconPath(name, "application-x-executable")
    }

    // Hyprland 0.55+ with a Lua config takes Lua dispatchers (hl.dsp.*); older
    // builds only know the classic names. Try Lua first, fall back to classic.
    function dispatch(lua, classic) {
        if (!Hyprland.monitors || Hyprland.monitors.values.length === 0) {
            lastError = "Hyprland is not reachable"
            return false
        }
        lastError = ""
        Quickshell.execDetached(["sh", "-c", 'hyprctl dispatch "$1" || hyprctl dispatch "$2"', "sh", lua, classic])
        return true
    }

    function lstr(v) { return JSON.stringify(String(v).replace(/[\u0000-\u001f]/g, " ")) }   // Lua string literal
    function target(ws) { return isSpecial(ws) ? String(ws.name) : String(ws.id) }
    function wsLua(ws) { return isSpecial(ws) ? lstr(ws.name) : String(ws.id) }
    function winLua(t) { return lstr("address:" + address(t)) }

    function gotoWorkspace(ws) {
        if (isSpecial(ws)) {
            var n = String(ws.name).replace("special:", "")
            dispatch("hl.dsp.workspace.toggle_special(" + lstr(n) + ")", "togglespecialworkspace " + n)
        } else {
            dispatch("hl.dsp.focus({ workspace = " + ws.id + " })", "workspace " + ws.id)
        }
    }
    function focusWindow(t) {
        return dispatch("hl.dsp.focus({ window = " + winLua(t) + " })", "focuswindow address:" + address(t))
    }
    function closeWindow(t) {
        return dispatch("hl.dsp.window.close({ window = " + winLua(t) + " })", "closewindow address:" + address(t))
    }
    function moveWindow(t, ws) {
        return dispatch("hl.dsp.window.move({ workspace = " + wsLua(ws) + ", follow = false, window = " + winLua(t) + " })",
                        "movetoworkspacesilent " + target(ws) + ",address:" + address(t))
    }

    function newWorkspaceId() {
        var ids = [], vals = Hyprland.workspaces ? Hyprland.workspaces.values : []
        for (var i = 0; i < vals.length; i++) if (vals[i] && vals[i].id > 0) ids.push(vals[i].id)
        return L.nextFreeId(ids)
    }
    function moveWindowToNew(t) {
        var id = newWorkspaceId()
        return dispatch("hl.dsp.window.move({ workspace = " + id + ", follow = false, window = " + winLua(t) + " })",
                        "movetoworkspacesilent " + id + ",address:" + address(t))
    }
    function createWorkspace() {
        var id = newWorkspaceId()
        return dispatch("hl.dsp.focus({ workspace = " + id + " })", "workspace " + id)
    }

    // Empty name restores Hyprland's default (the id). Regular workspaces only.
    function renameWorkspace(ws, name) {
        if (isSpecial(ws)) return false
        var n = String(name).replace(/[\u0000-\u001f]/g, " ").trim()
        return dispatch("hl.dsp.workspace.rename({ workspace = " + ws.id + ", name = " + lstr(n) + " })",
                        "renameworkspace " + ws.id + " " + n)
    }

    function refresh() {
        Hyprland.refreshMonitors()
        Hyprland.refreshWorkspaces()
        Hyprland.refreshToplevels()
    }

    onOpenChanged: if (open) refresh()

    // Event-driven: only window/workspace/monitor events trigger a (debounced)
    // geometry refresh, and only while the overview is visible.
    readonly property var watched: ({
        openwindow: 1, closewindow: 1, movewindow: 1, movewindowv2: 1, changefloatingmode: 1,
        fullscreen: 1, workspacev2: 1, createworkspacev2: 1, destroyworkspacev2: 1,
        renameworkspace: 1, activespecialv2: 1, monitoraddedv2: 1, monitorremoved: 1
    })
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (root.open && root.watched[event.name]) debounce.restart()
        }
    }
    Timer { id: debounce; interval: 80; onTriggered: root.refresh() }
}
