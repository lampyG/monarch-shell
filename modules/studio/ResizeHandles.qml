import QtQuick
import qs.theme

// Eight resize handles (corners + edges) around a widget proxy. Pointer
// positions are reported as travel in `space` (a fixed item such as the whole
// editor canvas) so the maths stays stable while the proxy moves underneath.
Item {
    id: root
    property Item space
    property bool selected: false

    signal started(string handle)
    signal dragged(string handle, real dx, real dy, int modifiers)
    signal finished()

    readonly property var handles: ["nw", "n", "ne", "e", "se", "s", "sw", "w"]

    Repeater {
        model: root.handles
        delegate: Item {
            id: grip
            required property string modelData
            readonly property bool corner: modelData.length === 2
            readonly property bool west: modelData.indexOf("w") >= 0
            readonly property bool east: modelData.indexOf("e") >= 0
            readonly property bool north: modelData.indexOf("n") >= 0
            readonly property bool south: modelData.indexOf("s") >= 0

            width: corner ? 14 : (north || south ? Math.max(8, root.width - 28) : 8)
            height: corner ? 14 : (east || west ? Math.max(8, root.height - 28) : 8)
            x: corner ? (west ? -7 : root.width - 7)
                : (north || south ? 14 : (west ? -4 : root.width - 4))
            y: corner ? (north ? -7 : root.height - 7)
                : (east || west ? 14 : (north ? -4 : root.height - 4))

            Rectangle {
                visible: grip.corner
                anchors.fill: parent
                radius: 4
                color: area.pressed || root.selected ? Theme.accent : Theme.accentFill
                border.width: 1
                border.color: Theme.accent
            }
            // Edge handles only show a thin highlight on hover.
            Rectangle {
                visible: !grip.corner && area.containsMouse
                anchors.centerIn: parent
                width: grip.north || grip.south ? parent.width : 2
                height: grip.north || grip.south ? 2 : parent.height
                color: Theme.accent
            }

            MouseArea {
                id: area
                anchors.fill: parent
                hoverEnabled: true
                preventStealing: true
                cursorShape: {
                    if (grip.modelData === "n" || grip.modelData === "s") return Qt.SizeVerCursor
                    if (grip.modelData === "e" || grip.modelData === "w") return Qt.SizeHorCursor
                    if (grip.modelData === "nw" || grip.modelData === "se") return Qt.SizeFDiagCursor
                    return Qt.SizeBDiagCursor
                }
                property real startX: 0
                property real startY: 0
                onPressed: function(mouse) {
                    var p = mapToItem(root.space, mouse.x, mouse.y)
                    startX = p.x
                    startY = p.y
                    root.started(grip.modelData)
                }
                onPositionChanged: function(mouse) {
                    if (!pressed) return
                    var p = mapToItem(root.space, mouse.x, mouse.y)
                    root.dragged(grip.modelData, p.x - startX, p.y - startY, mouse.modifiers)
                }
                onReleased: root.finished()
                onCanceled: root.finished()
            }
        }
    }
}
