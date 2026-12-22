.pragma library

// Undo/redo over opaque snapshots (JSON strings). Pure functions: every call
// returns a new history object, so QML bindings can watch one property.
//   history = { past: [snapshot...], future: [snapshot...] }

var LIMIT = 100

function create() { return { past: [], future: [] } }

function canUndo(h) { return h.past.length > 0 }
function canRedo(h) { return h.future.length > 0 }

// Record `before` as an undo point. Identical consecutive snapshots are
// ignored so no-op edits do not pollute the stack. Clears the redo branch.
function push(h, before) {
    if (h.past.length > 0 && h.past[h.past.length - 1] === before) return h
    var past = h.past.concat([before])
    if (past.length > LIMIT) past = past.slice(past.length - LIMIT)
    return { past: past, future: [] }
}

// Returns { history, snapshot } where snapshot is what to restore (or null).
function undo(h, current) {
    if (h.past.length === 0) return { history: h, snapshot: null }
    var snap = h.past[h.past.length - 1]
    return {
        history: { past: h.past.slice(0, -1), future: h.future.concat([current]) },
        snapshot: snap
    }
}

function redo(h, current) {
    if (h.future.length === 0) return { history: h, snapshot: null }
    var snap = h.future[h.future.length - 1]
    return {
        history: { past: h.past.concat([current]), future: h.future.slice(0, -1) },
        snapshot: snap
    }
}

if (typeof module !== "undefined") module.exports = {
    create: create, canUndo: canUndo, canRedo: canRedo, push: push, undo: undo, redo: redo
}
