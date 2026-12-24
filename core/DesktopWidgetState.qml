pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "Util.js" as Util
import "EditHistory.js" as EditHistory
import "LayoutIO.js" as LayoutIO
import "Monitors.js" as Monitors
import "Spin.js" as Spin

// Separate concepts: WidgetRegistry holds widget definitions; this singleton
// holds placed instances and the in-progress edit-mode draft. Geometry is
// normalized (0..1) so layouts survive different monitor sizes.
Singleton {
    id: state

    property bool editMode: false
    property bool browserOpen: false
    property bool themeOpen: false
    property string selectedId: ""

    property var instances: []
    property var draft: []

    // Undo/redo for the edit-mode draft (see EditHistory.js). Only the draft is
    // ever recorded; saved instances are never touched by undo.
    property var history: EditHistory.create()
    readonly property bool canUndo: editMode && EditHistory.canUndo(history)
    readonly property bool canRedo: editMode && EditHistory.canRedo(history)
    // True while a pointer drag is in progress: the whole drag is one undo step.
    property bool gestureActive: false
    // Last import/export outcome, shown in the editor toolbar.
    property string statusMessage: ""

    readonly property int minW: 160
    readonly property int maxW: 640
    readonly property int minH: 96
    readonly property int maxH: 360

    function snapshot() { return JSON.stringify(draft) }

    // Call before mutating the draft. No-op outside edit mode or mid-gesture.
    function record() {
        if (!editMode) return
        if (gestureActive) {
            // A drag becomes one undo step, recorded on its first real change
            // so a plain click leaves no empty step behind.
            if (!gestureRecorded) {
                history = EditHistory.push(history, gestureBefore)
                gestureRecorded = true
            }
            return
        }
        history = EditHistory.push(history, snapshot())
    }

    // Sliders and text fields fire many changes per interaction; edits to the
    // same field within a short window share one undo step.
    property string coalesceKey: ""
    property double coalesceAt: 0
    function recordCoalesced(key) {
        var now = Date.now()
        var same = key === coalesceKey && now - coalesceAt < 800
        coalesceKey = key
        coalesceAt = now
        if (!same) record()
    }

    property string gestureBefore: ""
    property bool gestureRecorded: false

    function beginGesture() {
        if (!editMode || gestureActive) return
        gestureBefore = snapshot()
        gestureRecorded = false
        gestureActive = true
    }

    function endGesture() { gestureActive = false }

    function restore(text) {
        try { draft = JSON.parse(text) } catch (e) { return }
        if (selectedId && !find(draft, selectedId)) selectedId = ""
    }

    function undo() {
        if (!canUndo) return
        var r = EditHistory.undo(history, snapshot())
        history = r.history
        if (r.snapshot !== null) restore(r.snapshot)
    }

    function redo() {
        if (!canRedo) return
        var r = EditHistory.redo(history, snapshot())
        history = r.history
        if (r.snapshot !== null) restore(r.snapshot)
    }

    // Instances are mutated in place while dragging; reassigning the active
    // list is what notifies bindings (geometry etc.) that something changed.
    function touch() {
        // While editing only the draft changes; saved instances and the file
        // are untouched until saveEdit() commits the draft.
        if (editMode) draft = draft.slice()
        else {
            instances = instances.slice()
            persist()
        }
    }

    // Definitions may override the global size caps (the visualizer can grow
    // to the edge of the screen instead of stopping at the default maximum).
    function limitsFor(widgetId) {
        var def = WidgetRegistry.definition(widgetId)
        return {
            minW: def && def.minWidth > 0 ? def.minWidth : minW,
            maxW: def && def.maxWidth > 0 ? def.maxWidth : maxW,
            minH: def && def.minHeight > 0 ? def.minHeight : minH,
            maxH: def && def.maxHeight > 0 ? def.maxHeight : maxH
        }
    }

    function normalize(raw) {
        if (!raw || typeof raw !== "object") return null
        var def = WidgetRegistry.definition(raw.widgetId)
        if (!def) return null
        var lim = limitsFor(raw.widgetId)
        var w = Util.clamp(Number(raw.w) || def.width, lim.minW, lim.maxW)
        var h = Util.clamp(Number(raw.h) || def.height, lim.minH, lim.maxH)
        var settings = raw.settings && typeof raw.settings === "object"
            ? Util.clone(raw.settings) : {}
        settings = WidgetRegistry.coerceSettings(def.id, settings)
        if (settings.background !== false) settings.background = true
        return {
            id: raw.id && typeof raw.id === "string" ? raw.id : newId(),
            widgetId: def.id,
            screen: raw.screen && typeof raw.screen === "string" ? raw.screen : "",
            x: Util.clamp(Number(raw.x) || 0, def.offscreen ? -20 : 0, 0.999),
            y: Util.clamp(Number(raw.y) || 0, def.offscreen ? -20 : 0, 0.999),
            w: w,
            h: h,
            settings: settings
        }
    }

    // Fit an instance's size and position to a screen. Off-screen widgets may be
    // bigger than it and hang over its edges.
    function fitToScreen(item, sw, sh) {
        var lim = limitsFor(item.widgetId)
        var free = WidgetRegistry.offscreen(item.widgetId)
        item.w = Util.clamp(item.w, lim.minW, Math.max(lim.minW, free ? lim.maxW : Math.min(lim.maxW, sw)))
        item.h = Util.clamp(item.h, lim.minH, Math.max(lim.minH, free ? lim.maxH : Math.min(lim.maxH, sh)))
        var pos = Monitors.clampPosition(item.x, item.y, item.w, item.h, sw, sh, free)
        item.x = pos.x
        item.y = pos.y
    }

    function newId() {
        return "dw-" + Date.now().toString(36) + "-" + Math.floor(Math.random() * 100000).toString(36)
    }

    function applyLoaded(raw) {
        var out = []
        if (Util.isList(raw)) {
            for (var i = 0; i < raw.length; i++) {
                var item = normalize(raw[i])
                if (item) out.push(item)
            }
        }
        instances = out
        if (!editMode) draft = []
    }

    function persist() {
        // While editing, nothing is saved until saveEdit() commits the draft.
        if (editMode) return
        store.adapter.schemaVersion = 1
        store.adapter.initialized = true
        store.adapter.instances = Util.clone(instances)
        saveTimer.restart()
    }

    function defaults() {
        var screenName = Quickshell.screens.length > 0 ? Quickshell.screens[0].name : ""
        return [{
            id: "dw-clock-default",
            widgetId: "clock",
            screen: screenName,
            x: 0.78,
            y: 0.24,
            w: 240,
            h: 120,
            settings: {}
        }]
    }

    function resetDefaults() {
        var defs = defaults()
        if (editMode) draft = defs
        else {
            instances = defs
            persist()
        }
    }

    function resetDraft() {
        record()
        draft = defaults()
        selectedId = ""
    }

    function enterEdit() {
        if (editMode) return
        ShellState.closeAll()
        if (PopupEditState.editMode) PopupEditState.exit()
        draft = Util.clone(instances)
        history = EditHistory.create()
        gestureActive = false
        statusMessage = ""
        Settings.beginTransaction()
        editMode = true
        browserOpen = false
        themeOpen = false
        selectedId = ""
    }

    function saveEdit() {
        if (!editMode) return
        instances = Util.clone(draft)
        editMode = false
        themeOpen = false
        Settings.commitTransaction()
        persist()
        history = EditHistory.create()
        gestureActive = false
        browserOpen = false
        selectedId = ""
    }

    function cancelEdit() {
        if (!editMode) return
        // Discard the draft: saved instances and the file were never touched.
        // Theme previews made while editing are rolled back the same way.
        Settings.rollbackTransaction()
        themeOpen = false
        editMode = false
        browserOpen = false
        selectedId = ""
        draft = []
        history = EditHistory.create()
        gestureActive = false
    }

    function toggleEdit() {
        if (editMode) saveEdit()
        else enterEdit()
    }

    function add(widgetId, screenName) {
        if (!WidgetRegistry.definition(widgetId)) return ""
        var screen = screenName || (Quickshell.screens.length > 0 ? Quickshell.screens[0].name : "")
        var def = WidgetRegistry.definition(widgetId)
        var offset = (draft.length % 5) * 0.04
        var instance = {
            id: newId(),
            widgetId: widgetId,
            screen: screen,
            x: Util.clamp(0.62 + offset, 0, 0.9),
            y: Util.clamp(0.34 + offset, 0, 0.9),
            w: def.width,
            h: def.height,
            settings: {}
        }
        record()
        if (editMode) draft = draft.concat([instance])
        else instances = instances.concat([instance])
        selectedId = instance.id
        persist()
        return instance.id
    }

    function remove(id) {
        record()
        var out = []
        var target = editMode ? draft : instances
        for (var i = 0; i < target.length; i++)
            if (target[i].id !== id) out.push(target[i])
        if (editMode) draft = out
        else instances = out
        if (selectedId === id) selectedId = ""
        persist()
    }

    function duplicate(id) {
        var target = editMode ? draft : instances
        for (var i = 0; i < target.length; i++) {
            if (target[i].id !== id) continue
            record()
            var copy = Util.clone(target[i])
            copy.id = newId()
            var on = screenByName(copy.screen)
            if (WidgetRegistry.offscreen(copy.widgetId) && on) {
                copy.x += 0.05
                copy.y += 0.05
                fitToScreen(copy, on.width, on.height)
            } else {
                copy.x = Util.clamp(copy.x + 0.05, 0, 0.9)
                copy.y = Util.clamp(copy.y + 0.05, 0, 0.9)
            }
            if (editMode) draft = draft.concat([copy])
            else instances = instances.concat([copy])
            selectedId = copy.id
            persist()
            return copy.id
        }
        return ""
    }

    function find(list, id) {
        for (var i = 0; i < list.length; i++)
            if (list[i].id === id) return list[i]
        return null
    }

    function get(id) {
        return find(editMode ? draft : instances, id)
    }

    // Per-instance settings. A missing background key means visible background.
    function setting(id, key, fallback) {
        var item = find(editMode ? draft : instances, id)
        if (!item || !item.settings) return fallback
        var value = item.settings[key]
        return value === undefined ? fallback : value
    }

    function setSetting(id, key, value) {
        var item = find(editMode ? draft : instances, id)
        if (!item) return
        recordCoalesced(id + ":" + key)
        if (!item.settings) item.settings = {}
        item.settings[key] = WidgetRegistry.coerceValue(item.widgetId, key, value)
        touch()
    }

    // Background shapes a widget can cycle through (see components/shapes.js).
    readonly property var shapes: ["rounded", "cookie12", "cookie9", "flower", "sunny", "circle"]

    function shapeFor(id) {
        var name = setting(id, "shape", "rounded")
        return shapes.indexOf(name) >= 0 ? name : "rounded"
    }

    // "Bare" widgets (the Shape widget) draw themselves: no card, and "next
    // shape" steps through their own figures instead of card backgrounds.
    function isBare(id) {
        var item = get(id)
        return item ? WidgetRegistry.bare(item.widgetId) : false
    }

    function cycleShape(id: string) {
        if (isBare(id)) {
            var item = get(id)
            var field = WidgetRegistry.schema(item.widgetId).filter(function(f) { return f.type === "shape" })[0]
            if (!field) return
            var at = field.values.indexOf(setting(id, field.key, field.default))
            setSetting(id, field.key, field.values[(at + 1) % field.values.length])
            return
        }
        var next = (shapes.indexOf(shapeFor(id)) + 1) % shapes.length
        setSetting(id, "shape", shapes[next])
    }

    // Spinning applies to visible backgrounds with a bumpy shape.
    readonly property var spinModes: [
        { key: "off", label: "No spinning" },
        { key: "spin", label: "Spinning" },
        { key: "beat", label: "Spin on beat" }
    ]

    function canSpin(id) {
        return Settings.data.materialShapes && backgroundVisible(id)
            && Spin.SHAPES.indexOf(shapeFor(id)) >= 0
    }

    function spinModeFor(id) { return Spin.mode(setting(id, "spin", "off")) }

    function spinSpeedFor(id) { return Spin.rpm(setting(id, "spinSpeed", Spin.DEFAULT_RPM)) }

    function pulseFor(id) { return setting(id, "pulse", false) === true }

    function backgroundVisible(id) {
        if (isBare(id)) return false
        return setting(id, "background", true) !== false
    }

    function toggleBackground(id: string) {
        state.setSetting(id, "background", !state.backgroundVisible(id))
    }

    // Where a widget sits: on the desktop, over windows, or over everything.
    readonly property var layers: [
        { key: "desktop", label: "Desktop" },
        { key: "top", label: "Above windows" },
        { key: "overlay", label: "Above everything" }
    ]

    function layerFor(id) {
        var name = setting(id, "layer", "desktop")
        return name === "top" || name === "overlay" ? name : "desktop"
    }

    function layerLabel(id) {
        var key = layerFor(id)
        return layers.filter(function(l) { return l.key === key })[0].label
    }

    function cycleLayer(id: string) {
        var key = layerFor(id)
        var next = key === "desktop" ? "top" : key === "top" ? "overlay" : "desktop"
        setSetting(id, "layer", next)
    }

    function move(id, x, y, screenWidth, screenHeight) {
        var item = find(editMode ? draft : instances, id)
        if (!item) return
        record()
        var sw = Math.max(1, screenWidth)
        var sh = Math.max(1, screenHeight)
        var pos = Monitors.clampPosition(x / sw, y / sh, item.w, item.h, sw, sh,
            WidgetRegistry.offscreen(item.widgetId))
        item.x = pos.x
        item.y = pos.y
        touch()
    }

    function resize(id, w, h, screenWidth, screenHeight) {
        var item = find(editMode ? draft : instances, id)
        if (!item) return
        record()
        var free = WidgetRegistry.offscreen(item.widgetId)
        var availW = free ? Infinity : screenWidth - item.x * screenWidth
        var availH = free ? Infinity : screenHeight - item.y * screenHeight
        var lim = limitsFor(item.widgetId)
        item.w = Util.clamp(w, lim.minW, Math.max(lim.minW, Math.min(lim.maxW, availW)))
        item.h = Util.clamp(h, lim.minH, Math.max(lim.minH, Math.min(lim.maxH, availH)))
        touch()
    }

    // Exact placement from the inspector or the snapping editor: pixels in
    // screen space, validated against the widget's limits and the screen.
    function place(id, rect, screenWidth, screenHeight) {
        var item = find(editMode ? draft : instances, id)
        if (!item) return
        record()
        var sw = Math.max(1, screenWidth), sh = Math.max(1, screenHeight)
        item.w = Util.num(rect.w, item.w)
        item.h = Util.num(rect.h, item.h)
        item.x = Util.num(rect.x, item.x * sw) / sw
        item.y = Util.num(rect.y, item.y * sh) / sh
        fitToScreen(item, sw, sh)
        touch()
    }

    function screenByName(name) {
        for (var i = 0; i < Quickshell.screens.length; i++)
            if (Quickshell.screens[i].name === name) return Quickshell.screens[i]
        return null
    }

    // Per-monitor layouts: widgets belong to a monitor by name.
    function moveToScreen(id, screenName) {
        var item = find(editMode ? draft : instances, id)
        var target = screenByName(screenName)
        if (!item || !target || item.screen === screenName) return
        record()
        item.screen = screenName
        fitToScreen(item, target.width, target.height)
        touch()
    }

    // Copy every widget of one monitor onto another (replacing its widgets).
    function copyLayout(fromScreen, toScreen) {
        var target = screenByName(toScreen)
        if (!editMode || !target || fromScreen === toScreen) return 0
        record()
        var out = [], copied = 0
        for (var i = 0; i < draft.length; i++)
            if (draft[i].screen !== toScreen) out.push(draft[i])
        for (var j = 0; j < draft.length; j++) {
            if (draft[j].screen !== fromScreen) continue
            var c = Util.clone(draft[j])
            c.id = newId()
            c.screen = toScreen
            fitToScreen(c, target.width, target.height)
            out.push(c)
            copied++
        }
        draft = out
        selectedId = ""
        return copied
    }

    function screenNames() {
        var out = []
        for (var i = 0; i < Quickshell.screens.length; i++) out.push(Quickshell.screens[i].name)
        return out
    }

    // Used by workspace profiles. applyLayoutText commits straight to the saved
    // layout, so it refuses while the editor holds an uncommitted draft.
    function layoutText() { return LayoutIO.serialize(instances, Quickshell.screens, new Date().toISOString()) }

    function applyLayoutText(text) {
        if (editMode) return "Finish widget editing first."
        var res = LayoutIO.parse(text, { widgetIds: widgetIds(), screens: screenNames() })
        if (!res.ok) return res.error
        var out = []
        for (var i = 0; i < res.instances.length; i++) {
            var item = normalize(res.instances[i])
            if (item) { item.id = newId(); out.push(item) }
        }
        instances = out
        persist()
        return ""
    }

    // ---- import / export ----------------------------------------------------
    // Files live next to the saved layout. Export writes the layout currently
    // shown (draft while editing); import replaces the draft and is undoable,
    // so nothing is saved until the user presses Done.
    readonly property string exportPath: Quickshell.statePath("monarch-shell/widget-layout-export.json")
    readonly property string importPath: Quickshell.statePath("monarch-shell/widget-layout-import.json")

    function exportLayout() {
        var text = LayoutIO.serialize(editMode ? draft : instances, Quickshell.screens, new Date().toISOString())
        Quickshell.execDetached(["sh", "-c", 'umask 077; mkdir -p "$(dirname "$2")" && printf %s "$1" > "$2"',
            "sh", text, exportPath])
        statusMessage = "Exported to " + exportPath
        return exportPath
    }

    function importLayoutText(text) {
        var res = LayoutIO.parse(text, { widgetIds: widgetIds(), screens: screenNames() })
        if (!res.ok) { statusMessage = "Import failed: " + res.error; return false }
        if (!editMode) enterEdit()
        record()
        var out = []
        for (var i = 0; i < res.instances.length; i++) {
            var item = normalize(res.instances[i])
            if (item) { item.id = newId(); out.push(item) }
        }
        draft = out
        selectedId = ""
        statusMessage = "Imported " + out.length + " widget" + (out.length === 1 ? "" : "s")
            + (res.warnings.length > 0 ? " — " + res.warnings.join(" ") : "") + ". Press Done to keep."
        return true
    }

    function widgetIds() {
        var out = []
        for (var i = 0; i < WidgetRegistry.definitions.length; i++) out.push(WidgetRegistry.definitions[i].id)
        return out
    }

    function importLayout() {
        importReader.running = true
    }

    Process {
        id: importReader
        command: ["cat", state.importPath]
        stdout: StdioCollector { onStreamFinished: state.importLayoutText(text) }
        stderr: StdioCollector {
            onStreamFinished: if (text.trim() !== "") state.statusMessage = "Import failed: cannot read " + state.importPath
        }
    }

    // Stable ids, not objects: delegates look their data up by id so a drag
    // never destroys the delegate that owns the mouse grab.
    // Connected monitor names, first = primary. Widgets saved for a monitor
    // that is not connected are shown on the primary one (the saved layout is
    // untouched, so replugging restores them).
    readonly property var connectedNames: Monitors.names(Quickshell.screens)

    function idsForScreen(screenName) {
        return instancesForScreen(screenName).map(function(i) { return i.id })
    }

    function instancesForScreen(screenName) {
        return Monitors.visibleFor(editMode ? draft : instances, screenName, connectedNames)
    }

    FileView {
        id: store
        path: Quickshell.statePath("monarch-shell/desktop-widgets.json")
        atomicWrites: true
        watchChanges: true
        printErrors: false

        adapter: JsonAdapter {
            property int schemaVersion: 1
            property bool initialized: false
            property var instances: []
        }

        onLoaded: {
            if (adapter.schemaVersion < 1) {
                adapter.schemaVersion = 1
                saveTimer.restart()
            }
            if (!adapter.initialized && (!Util.isList(adapter.instances) || adapter.instances.length === 0)) {
                state.resetDefaults()
                return
            }
            applyLoaded(adapter.instances)
        }
        onFileChanged: if (!editMode) reload()
        onLoadFailed: function(error) {
            if (error === FileViewError.FileNotFound) {
                state.resetDefaults()
                return
            }
            console.warn("monarch-shell: desktop widget layout failed to load:", error)
        }
    }

    Timer {
        id: saveTimer
        interval: 40
        onTriggered: store.writeAdapter()
    }

    IpcHandler {
        target: "widget-editor"
        function toggle() { state.toggleEdit() }
        function enter() { state.enterEdit() }
        function save() { state.saveEdit() }
        function cancel() { state.cancelEdit() }
        function add(widgetId: string) { state.add(widgetId) }
        function toggleBackground(id: string) { state.toggleBackground(id) }
        function reset() {
            state.cancelEdit()
            state.resetDefaults()
        }
        function undo() { state.undo() }
        function redo() { state.redo() }
        function exportLayout(): string { return state.exportLayout() }
        function importLayout() { state.importLayout() }
    }
}
