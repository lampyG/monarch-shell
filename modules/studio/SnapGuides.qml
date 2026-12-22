import QtQuick
import qs.theme

// Alignment guides drawn while dragging or resizing. `guides` comes from
// core/Layout.js: [{ orient: "v"|"h", pos, from, to }] in screen pixels.
Item {
    id: root
    property var guides: []
    enabled: false

    Repeater {
        model: root.guides
        delegate: Rectangle {
            required property var modelData
            readonly property bool vertical: modelData.orient === "v"
            x: vertical ? Math.round(modelData.pos) : Math.round(modelData.from)
            y: vertical ? Math.round(modelData.from) : Math.round(modelData.pos)
            width: vertical ? 1 : Math.max(1, Math.round(modelData.to - modelData.from))
            height: vertical ? Math.max(1, Math.round(modelData.to - modelData.from)) : 1
            color: Theme.accent
            opacity: 0.9
        }
    }
}
