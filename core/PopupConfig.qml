pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "Util.js" as Util
import "MotionData.js" as MotionData

// Layout and behaviour of the four popups, editable from the popup editor.
// Geometry is stored as `along` (length along its edge) and `across` (depth
// away from the edge), so a popup keeps its proportions when it is dragged to
// an edge of the other orientation. `ratio` is its centre along the edge.
Singleton {
    id: root

    readonly property var feels: MotionData.feelKeys()

    // Everything the editor knows about each popup. `base` is the factory
    // layout, `limits` bounds the resize handles, `blocks` are the widgets a
    // popup can show, hide and reorder (listed in default order).
    readonly property var registry: [
        {
            id: "top", name: "Top bar", glyph: "\uf0c9", docked: true,
            edges: ["top", "bottom"],
            base: { edge: "top", ratio: 0.5, along: 1200, across: 44, feel: "fast" },
            limits: { alongMin: 480, alongMax: 2400, acrossMin: 36, acrossMax: 96 },
            blocks: [
                { key: "launcher",   label: "Launcher button", glyph: "\uf013" },
                { key: "workspaces", label: "Workspaces",      glyph: "\uf009" },
                { key: "title",      label: "Window title",    glyph: "\uf2d0" },
                { key: "clock",      label: "Clock",           glyph: "\uf017" },
                { key: "tray",       label: "System tray",     glyph: "\uf1e6" },
                { key: "wifi",       label: "Wi-Fi",           glyph: "\uf1eb" },
                { key: "volume",     label: "Volume",          glyph: "\uf028" },
                { key: "battery",    label: "Battery",         glyph: "\uf240" },
                { key: "layout",     label: "Keyboard layout", glyph: "\uf11c" }
            ]
        },
        {
            id: "side", name: "Wallpapers", glyph: "\uf03e", docked: false,
            edges: ["left", "right"],
            base: { edge: "left", ratio: 0.5, along: 640, across: 400, feel: "jelly" },
            limits: { alongMin: 320, alongMax: 1100, acrossMin: 280, acrossMax: 700 },
            blocks: [
                { key: "search", label: "Search box",    glyph: "\uf002" },
                { key: "colors", label: "Colour filter", glyph: "\uf1fc" }
            ]
        },
        {
            id: "quick", name: "Quick access", glyph: "\uf0e7", docked: false,
            edges: ["top", "bottom", "left", "right"],
            base: { edge: "bottom", ratio: 0.75, along: 440, across: 540, feel: "jelly" },
            limits: { alongMin: 320, alongMax: 760, acrossMin: 200, acrossMax: 680 },
            blocks: [
                { key: "wifi",      label: "Wi-Fi",           glyph: "\uf1eb" },
                { key: "bluetooth", label: "Bluetooth",       glyph: "\uf293" },
                { key: "volume",    label: "Volume",          glyph: "\uf028" },
                { key: "battery",   label: "Battery",         glyph: "\uf240" },
                { key: "brightness", label: "Brightness",      glyph: "\uf185" },
                { key: "profile",   label: "Power mode",      glyph: "\uf0e7" },
                { key: "toggles",   label: "Airplane & night light", glyph: "\uf072" },
                { key: "pages",     label: "Page shortcuts",  glyph: "\uf0c9" },
                { key: "media",     label: "Media player",    glyph: "\uf04b", divider: true },
                { key: "switches",  label: "Shell switches",  glyph: "\uf205", divider: true }
            ]
        },
        {
            id: "launcher", name: "Launcher", glyph: "\uf002", docked: false,
            edges: ["top", "bottom", "left", "right"],
            base: { edge: "bottom", ratio: 0.5, along: 600, across: 440, feel: "fast" },
            limits: { alongMin: 400, alongMax: 960, acrossMin: 260, acrossMax: 720 },
            blocks: []
        },
        {
            id: "notifications", name: "Notifications", glyph: "\uf0f3", docked: false,
            edges: ["left", "right"],
            base: { edge: "right", ratio: 0.25, along: 520, across: 420, feel: "soft" },
            limits: { alongMin: 320, alongMax: 900, acrossMin: 260, acrossMax: 720 },
            blocks: [
                { key: "list",  label: "Notification list", glyph: "\uf03a" },
                { key: "clear", label: "Clear button",      glyph: "\uf1f8" }
            ]
        },
        {
            // Not editable in the popup editor: it always hangs from the top
            // bar (and the bar grows into it), so only its size is stored.
            id: "dashboard", name: "Dashboard", glyph: "\uf0e4", docked: true, hidden: true,
            edges: ["top", "bottom"],
            base: { edge: "top", ratio: 0.5, along: 760, across: 420, feel: "jelly" },
            limits: { alongMin: 560, alongMax: 1400, acrossMin: 280, acrossMax: 720 },
            blocks: []
        }
    ]

    // What the popup editor lists.
    readonly property var editable: registry.filter(function(d) { return !d.hidden })

    property var layout: normalizeAll({})

    // ---- lookups -----------------------------------------------------------

    function def(id) {
        for (var i = 0; i < registry.length; i++)
            if (registry[i].id === id) return registry[i]
        return null
    }

    function limits(id) {
        var d = def(id)
        return d ? d.limits : { alongMin: 0, alongMax: 0, acrossMin: 0, acrossMax: 0 }
    }

    function get(id, key) {
        var c = layout[id]
        return c ? c[key] : undefined
    }

    function isHorizontal(id) {
        var e = get(id, "edge")
        return e === "top" || e === "bottom"
    }

    // On-screen size of a popup body, kept inside the monitor.
    function bodyWidth(id, screenW, screenH) {
        var c = layout[id]
        if (!c) return 0
        var v = (c.edge === "top" || c.edge === "bottom") ? c.along : c.across
        return Math.max(0, Math.min(v, screenW - 24))
    }

    function bodyHeight(id, screenW, screenH) {
        var c = layout[id]
        if (!c) return 0
        var v = (c.edge === "top" || c.edge === "bottom") ? c.across : c.along
        return Math.max(0, Math.min(v, screenH - 24))
    }

    // ---- normalisation -----------------------------------------------------

    function normalizeBlocks(d, raw) {
        var out = []
        var seen = {}
        var list = raw && typeof raw.length === "number" ? raw : []
        for (var i = 0; i < list.length; i++) {
            var item = list[i]
            if (!item || typeof item.key !== "string" || seen[item.key]) continue
            if (!blockDefIn(d, item.key)) continue
            out.push({ key: item.key, on: item.on !== false })
            seen[item.key] = true
        }
        for (var j = 0; j < d.blocks.length; j++)
            if (!seen[d.blocks[j].key]) out.push({ key: d.blocks[j].key, on: true })
        return out
    }

    function blockDefIn(d, key) {
        for (var i = 0; i < d.blocks.length; i++)
            if (d.blocks[i].key === key) return d.blocks[i]
        return null
    }

    function normalize(id, raw) {
        var d = def(id)
        if (!d) return null
        var b = d.base
        var r = raw && typeof raw === "object" ? raw : {}
        var lim = d.limits
        return {
            edge: d.edges.indexOf(r.edge) >= 0 ? r.edge : b.edge,
            ratio: Util.clamp(Util.num(r.ratio, b.ratio), 0.02, 0.98),
            along: Math.round(Util.clamp(Util.num(r.along, b.along), lim.alongMin, lim.alongMax)),
            across: Math.round(Util.clamp(Util.num(r.across, b.across), lim.acrossMin, lim.acrossMax)),
            feel: feels.indexOf(r.feel) >= 0 ? r.feel : b.feel,
            enabled: r.enabled !== false,
            hoverReveal: r.hoverReveal !== false,
            autoClose: r.autoClose !== false,
            blocks: normalizeBlocks(d, r.blocks)
        }
    }

    function normalizeAll(raw) {
        var out = {}
        for (var i = 0; i < registry.length; i++)
            out[registry[i].id] = normalize(registry[i].id, raw ? raw[registry[i].id] : null)
        return out
    }

    // ---- editing -----------------------------------------------------------

    // Merge `changes` into one popup. Reassigning `layout` is what notifies
    // every binding (surfaces, ghosts, inspector) that something changed.
    function patch(id, changes) {
        if (!def(id)) return
        var merged = {}
        var cur = layout[id]
        for (var k in cur) merged[k] = cur[k]
        for (var c in changes) merged[c] = changes[c]
        var next = {}
        for (var key in layout) next[key] = layout[key]
        next[id] = normalize(id, merged)
        layout = next
        persist()
    }

    function reset(id) {
        var next = {}
        for (var key in layout) next[key] = layout[key]
        next[id] = normalize(id, null)
        layout = next
        persist()
    }

    function resetAll() {
        layout = normalizeAll({})
        persist()
    }

    // ---- widgets (blocks) --------------------------------------------------

    function blocks(id) {
        var c = layout[id]
        return c ? c.blocks : []
    }

    function blockDef(id, key) {
        var d = def(id)
        return d ? blockDefIn(d, key) : null
    }

    function blockOn(id, key) {
        var list = blocks(id)
        for (var i = 0; i < list.length; i++)
            if (list[i].key === key) return list[i].on
        return true
    }

    // Keys of the shown blocks, in order.
    function visibleBlocks(id) {
        var list = blocks(id)
        var out = []
        for (var i = 0; i < list.length; i++)
            if (list[i].on) out.push(list[i].key)
        return out
    }

    function setBlock(id, key, on) {
        var list = Util.clone(blocks(id))
        for (var i = 0; i < list.length; i++)
            if (list[i].key === key) list[i].on = !!on
        patch(id, { blocks: list })
    }

    function moveBlock(id, key, delta) {
        var list = Util.clone(blocks(id))
        var from = -1
        for (var i = 0; i < list.length; i++)
            if (list[i].key === key) from = i
        var to = from + delta
        if (from < 0 || to < 0 || to >= list.length) return
        var tmp = list[from]
        list[from] = list[to]
        list[to] = tmp
        patch(id, { blocks: list })
    }

    // ---- persistence -------------------------------------------------------

    function applyLoaded(text) {
        var parsed = {}
        try { parsed = text ? JSON.parse(text) : {} }
        catch (e) { console.warn("monarch-shell: popup layout is not valid JSON, using defaults") }
        if (parsed.schemaVersion !== undefined && parsed.schemaVersion > 1)
            console.warn("monarch-shell: popup layout is from a newer version; unknown fields are ignored")
        layout = normalizeAll(parsed)
    }

    function persist() {
        store.adapter.schemaVersion = 1
        store.adapter.json = JSON.stringify(layout)
        saveTimer.restart()
    }

    FileView {
        id: store
        path: Quickshell.statePath("monarch-shell/popups.json")
        atomicWrites: true
        watchChanges: true
        printErrors: false
        adapter: JsonAdapter {
            property int schemaVersion: 1
            property string json: ""
        }
        onLoaded: root.applyLoaded(adapter.json)
        // Our own writes echo back here; ignore them while dragging so an
        // older file never yanks a popup away from the pointer.
        onFileChanged: if (!PopupEditState.editMode) reload()
        onLoadFailed: function(error) {
            if (error === FileViewError.FileNotFound) return
            console.warn("monarch-shell: popup layout failed to load:", error)
        }
    }

    Timer { id: saveTimer; interval: 60; onTriggered: store.writeAdapter() }
}
