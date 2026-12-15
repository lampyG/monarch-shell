pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Separate concepts: WidgetRegistry holds widget definitions; this singleton
// holds placed instances and the in-progress edit-mode draft. Geometry is
// normalized (0..1) so layouts survive different monitor sizes.
Singleton {
    id: state

    property bool editMode: false
    property bool browserOpen: false
    property string selectedId: ""

    property var instances: []
    property var draft: []

    readonly property int minW: 160
    readonly property int maxW: 640
    readonly property int minH: 96
    readonly property int maxH: 360

    // Instances are mutated in place while dragging; reassigning the active
    // list is what notifies bindings (geometry etc.) that something changed.
    function touch() {
        if (editMode) draft = draft.slice()
        else instances = instances.slice()
        persist()
    }

    function clone(value) {
        return JSON.parse(JSON.stringify(value))
    }

    // JsonAdapter exposes JSON arrays as QML sequences, where Array.isArray()
    // is false. Detect them by length instead.
    function isList(value) {
        return value && typeof value.length === "number"
    }

    function clamp(value, min, max) {
        return Math.max(min, Math.min(max, value))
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
        var w = clamp(Number(raw.w) || def.width, lim.minW, lim.maxW)
        var h = clamp(Number(raw.h) || def.height, lim.minH, lim.maxH)
        var settings = raw.settings && typeof raw.settings === "object"
            ? clone(raw.settings) : {}
        if (settings.background !== false) settings.background = true
        return {
            id: raw.id && typeof raw.id === "string" ? raw.id : newId(),
            widgetId: def.id,
            screen: raw.screen && typeof raw.screen === "string" ? raw.screen : "",
            x: clamp(Number(raw.x) || 0, 0, 0.98),
            y: clamp(Number(raw.y) || 0, 0, 0.98),
            w: w,
            h: h,
            settings: settings
        }
    }

    function newId() {
        return "dw-" + Date.now().toString(36) + "-" + Math.floor(Math.random() * 100000).toString(36)
    }

    function applyLoaded(raw) {
        var out = []
        if (isList(raw)) {
            for (var i = 0; i < raw.length; i++) {
                var item = normalize(raw[i])
                if (item) out.push(item)
            }
        }
        instances = out
        if (!editMode) draft = []
    }

    function persist() {
        if (editMode) instances = clone(draft)
        store.adapter.initialized = true
        store.adapter.instances = clone(instances)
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
        instances = defaults()
        persist()
    }

    function resetDraft() {
        draft = defaults()
        selectedId = ""
        persist()
    }

    function enterEdit() {
        if (editMode) return
        if (PopupEditState.editMode) PopupEditState.exit()
        draft = clone(instances)
        editMode = true
        browserOpen = false
        selectedId = ""
    }

    function saveEdit() {
        if (!editMode) return
        instances = clone(draft)
        persist()
        editMode = false
        browserOpen = false
        selectedId = ""
    }

    function cancelEdit() {
        if (!editMode) return
        // All edits are persisted immediately; closing never discards widgets.
        instances = clone(draft)
        editMode = false
        browserOpen = false
        selectedId = ""
        draft = []
        persist()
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
            x: clamp(0.62 + offset, 0, 0.9),
            y: clamp(0.34 + offset, 0, 0.9),
            w: def.width,
            h: def.height,
            settings: {}
        }
        if (editMode) draft = draft.concat([instance])
        else instances = instances.concat([instance])
        selectedId = instance.id
        persist()
        return instance.id
    }

    function remove(id) {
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
            var copy = clone(target[i])
            copy.id = newId()
            copy.x = clamp(copy.x + 0.05, 0, 0.9)
            copy.y = clamp(copy.y + 0.05, 0, 0.9)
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
        if (!item.settings) item.settings = {}
        item.settings[key] = value
        touch()
    }

    // Background shapes a widget can cycle through (see components/shapes.js).
    readonly property var shapes: ["rounded", "cookie12", "cookie9", "flower", "sunny", "circle"]

    function shapeFor(id) {
        var name = setting(id, "shape", "rounded")
        return shapes.indexOf(name) >= 0 ? name : "rounded"
    }

    function cycleShape(id: string) {
        var next = (shapes.indexOf(shapeFor(id)) + 1) % shapes.length
        setSetting(id, "shape", shapes[next])
    }

    function backgroundVisible(id) {
        return setting(id, "background", true) !== false
    }

    function toggleBackground(id: string) {
        state.setSetting(id, "background", !state.backgroundVisible(id))
    }

    function move(id, x, y, screenWidth, screenHeight) {
        var item = find(editMode ? draft : instances, id)
        if (!item) return
        var sw = Math.max(1, screenWidth)
        var sh = Math.max(1, screenHeight)
        item.x = clamp(x / sw, 0, Math.max(0, sw - item.w) / sw)
        item.y = clamp(y / sh, 0, Math.max(0, sh - item.h) / sh)
        touch()
    }

    function resize(id, w, h, screenWidth, screenHeight) {
        var item = find(editMode ? draft : instances, id)
        if (!item) return
        var availW = screenWidth - item.x * screenWidth
        var availH = screenHeight - item.y * screenHeight
        var lim = limitsFor(item.widgetId)
        item.w = clamp(w, lim.minW, Math.max(lim.minW, Math.min(lim.maxW, availW)))
        item.h = clamp(h, lim.minH, Math.max(lim.minH, Math.min(lim.maxH, availH)))
        touch()
    }

    // Stable ids, not objects: delegates look their data up by id so a drag
    // never destroys the delegate that owns the mouse grab.
    function idsForScreen(screenName) {
        var list = editMode ? draft : instances
        var out = []
        for (var i = 0; i < list.length; i++)
            if (list[i].screen === screenName) out.push(list[i].id)
        return out
    }

    function instancesForScreen(screenName) {
        var list = editMode ? draft : instances
        var out = []
        for (var i = 0; i < list.length; i++)
            if (list[i].screen === screenName) out.push(list[i])
        return out
    }

    FileView {
        id: store
        path: Quickshell.statePath("monarch-shell/desktop-widgets.json")
        watchChanges: true
        printErrors: false

        adapter: JsonAdapter {
            property int schemaVersion: 1
            property bool initialized: false
            property var instances: []
        }

        onLoaded: {
            if (!adapter.initialized && (!isList(adapter.instances) || adapter.instances.length === 0)) {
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
    }
}
