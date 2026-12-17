import QtQuick
import qs.core
import qs.theme
import qs.components

// A stand-in for one popup while the editor is open. It sits exactly where the
// real popup opens, shows what is inside it as little chips, and can be
// dragged to move (it docks to the nearest edge) or resized with its grips.
Item {
    id: ghost
    required property string popupId
    required property Item canvas

    readonly property var def: PopupConfig.def(popupId)
    readonly property bool selected: PopupEditState.selectedId === popupId
    readonly property bool active: PopupConfig.get(popupId, "enabled") === true
    readonly property string edge: PopupConfig.get(popupId, "edge")
    readonly property bool horizontal: edge === "top" || edge === "bottom"
    readonly property real sw: canvas.width
    readonly property real sh: canvas.height
    readonly property real gap: def && def.docked ? Theme.frameThickness : Theme.gap
    readonly property real bw: PopupConfig.bodyWidth(popupId, sw, sh)
    readonly property real bh: PopupConfig.bodyHeight(popupId, sw, sh)
    readonly property real mid: {
        var len = horizontal ? sw : sh
        var ratio = PopupConfig.get(popupId, "ratio")
        if ((def && def.docked) || len <= 0) return ratio * len
        var half = Math.min(len / 2, (horizontal ? bw : bh) / 2 + 12)
        return Math.max(half, Math.min(len - half, ratio * len))
    }
    readonly property bool compact: height < 96
    readonly property var shown: PopupConfig.visibleBlocks(popupId)
    property bool dragging: false

    // Same placement maths as Surface when fully open.
    x: edge === "left" ? gap : edge === "right" ? sw - bw - gap : mid - bw / 2
    y: edge === "top" ? gap : edge === "bottom" ? sh - bh - gap : mid - bh / 2
    width: bw
    height: bh
    z: selected ? 5 : 1

    Behavior on x { enabled: !ghost.dragging && !Theme.reduceMotion; NumberAnimation { duration: 170; easing.type: Easing.OutCubic } }
    Behavior on y { enabled: !ghost.dragging && !Theme.reduceMotion; NumberAnimation { duration: 170; easing.type: Easing.OutCubic } }
    Behavior on width { enabled: !ghost.dragging && !Theme.reduceMotion; NumberAnimation { duration: 170; easing.type: Easing.OutCubic } }
    Behavior on height { enabled: !ghost.dragging && !Theme.reduceMotion; NumberAnimation { duration: 170; easing.type: Easing.OutCubic } }

    // ---- pointer maths -----------------------------------------------------

    function dist(e, px, py) {
        return e === "left" ? px : e === "right" ? sw - px : e === "top" ? py : sh - py
    }
    function snap4(v) { return Math.round(v / 4) * 4 }

    // Drag the whole popup: dock to the nearest allowed edge (with some
    // hysteresis so it doesn't flicker between edges) and slide along it.
    function dragTo(px, py) {
        var best = ghost.edge
        var bestD = dist(best, px, py) - 80
        var list = def.edges
        for (var i = 0; i < list.length; i++) {
            var d = dist(list[i], px, py)
            if (d < bestD) { best = list[i]; bestD = d }
        }
        var horiz = best === "top" || best === "bottom"
        var len = horiz ? sw : sh
        var pos = horiz ? px : py
        var half = Math.min(PopupConfig.get(popupId, "along"), len - 24) / 2 + 12
        var ratio = Math.max(half / len, Math.min(1 - half / len, pos / len))
        if (Math.abs(pos - len / 2) < 14) ratio = 0.5   // magnetic centre
        PopupConfig.patch(popupId, { edge: best, ratio: ratio })
        PopupEditState.dragEdge = best
    }

    function dragAlong(px, py) {
        var len = horizontal ? sw : sh
        var pos = horizontal ? px : py
        var lim = PopupConfig.limits(popupId)
        var next = snap4(2 * Math.abs(pos - mid))
        next = Math.max(lim.alongMin, Math.min(Math.min(lim.alongMax, len - 24), next))
        var half = next / 2 + 12
        var ratio = Math.max(half / len, Math.min(1 - half / len, PopupConfig.get(popupId, "ratio")))
        PopupConfig.patch(popupId, { along: next, ratio: ratio })
    }

    function dragAcross(px, py) {
        var lim = PopupConfig.limits(popupId)
        var room = (horizontal ? sh : sw) - 24 - gap * 2
        var next = snap4(dist(edge, px, py) - gap)
        next = Math.max(lim.acrossMin, Math.min(Math.min(lim.acrossMax, room), next))
        PopupConfig.patch(popupId, { across: next })
    }

    // ---- look --------------------------------------------------------------

    opacity: active ? 1 : 0.55
    Behavior on opacity { NumberAnimation { duration: Theme.reduceMotion ? 0 : 140 } }

    Rectangle {
        anchors.fill: card
        anchors.margins: -5
        radius: card.radius + 5
        color: "transparent"
        border.width: 5
        border.color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.22)
        opacity: ghost.selected ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.reduceMotion ? 0 : 140 } }
    }

    Rectangle {
        id: card
        anchors.fill: parent
        radius: Math.min(Theme.radiusL, Math.min(width, height) / 2)
        border.width: ghost.selected ? 2 : 1
        border.color: ghost.selected ? Theme.accent : Theme.borderSubtle
        clip: true
        gradient: Gradient {
            GradientStop { position: 0; color: Theme.tint(Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.96), Theme.accent, ghost.selected ? 0.14 : 0.05) }
            GradientStop { position: 1; color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.96) }
        }

        Item {
            anchors.fill: parent
            anchors.margins: ghost.compact ? 8 : 12

            // Title: badge, name, optional "off" tag.
            Row {
                id: header
                spacing: 8
                height: 28
                anchors.top: ghost.compact ? undefined : parent.top
                anchors.verticalCenter: ghost.compact ? parent.verticalCenter : undefined

                MaterialShape {
                    width: 28
                    height: 28
                    shape: ghost.selected ? "cookie9" : "circle"
                    color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, ghost.selected ? 0.3 : 0.18)
                    Text {
                        anchors.centerIn: parent
                        text: ghost.def ? ghost.def.glyph : ""
                        color: Theme.accent
                        font { family: Theme.fontIcon; pixelSize: 13 }
                    }
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: ghost.def ? ghost.def.name : ""
                    color: Theme.fg
                    font { family: Theme.fontUi; pixelSize: Theme.sizeBody; weight: Font.DemiBold }
                }
                Rectangle {
                    visible: !ghost.active
                    anchors.verticalCenter: parent.verticalCenter
                    width: offText.implicitWidth + 14
                    height: 18
                    radius: 9
                    color: Qt.rgba(1, 1, 1, 0.1)
                    Text {
                        id: offText
                        anchors.centerIn: parent
                        text: "OFF"
                        color: Theme.muted
                        font { family: Theme.fontUi; pixelSize: 9; letterSpacing: 1; weight: Font.Bold }
                    }
                }
            }

            // Edge + size readout.
            Rectangle {
                id: readout
                anchors.right: parent.right
                anchors.top: ghost.compact ? undefined : parent.top
                anchors.verticalCenter: ghost.compact ? parent.verticalCenter : undefined
                height: 22
                width: readoutRow.implicitWidth + 16
                radius: 11
                color: Qt.rgba(1, 1, 1, 0.07)
                Row {
                    id: readoutRow
                    anchors.centerIn: parent
                    spacing: 6
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: ghost.edge === "top" ? "\uf062" : ghost.edge === "bottom" ? "\uf063"
                            : ghost.edge === "left" ? "\uf060" : "\uf061"
                        color: Theme.accent
                        font { family: Theme.fontIcon; pixelSize: 10 }
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: Math.round(ghost.bw) + " \u00d7 " + Math.round(ghost.bh)
                        color: Theme.muted
                        font { family: Theme.fontMono; pixelSize: 10 }
                    }
                }
            }

            // What the popup contains, as small chips. In the slim layout this
            // is one clipped row between the title and the readout.
            Item {
                id: previewBox
                clip: true
                anchors.left: ghost.compact ? header.right : parent.left
                anchors.leftMargin: ghost.compact ? 14 : 0
                anchors.right: ghost.compact ? readout.left : parent.right
                anchors.rightMargin: ghost.compact ? 10 : 0
                anchors.top: ghost.compact ? parent.top : header.bottom
                anchors.topMargin: ghost.compact ? (parent.height - 22) / 2 : 12
                anchors.bottom: parent.bottom
                anchors.bottomMargin: ghost.compact ? (parent.height - 22) / 2 : 0

                Flow {
                    width: previewBox.width
                    spacing: 6
                    Repeater {
                        model: ghost.shown
                        delegate: MiniChip {
                            required property string modelData
                            glyph: PopupConfig.blockDef(ghost.popupId, modelData).glyph
                            label: PopupConfig.blockDef(ghost.popupId, modelData).label
                        }
                    }
                }
            }

            // Popups without widgets get a neutral skeleton instead.
            Column {
                visible: ghost.shown.length === 0 && !ghost.compact
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: header.bottom
                anchors.topMargin: 14
                spacing: 8
                Rectangle { width: parent.width; height: 26; radius: 13; color: Qt.rgba(1, 1, 1, 0.08) }
                Rectangle { width: parent.width * 0.8; height: 14; radius: 7; color: Qt.rgba(1, 1, 1, 0.05) }
                Rectangle { width: parent.width * 0.62; height: 14; radius: 7; color: Qt.rgba(1, 1, 1, 0.05) }
                Rectangle { width: parent.width * 0.7; height: 14; radius: 7; color: Qt.rgba(1, 1, 1, 0.05) }
            }
        }

        // Drag the body to move the popup.
        MouseArea {
            anchors.fill: parent
            cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
            onPressed: {
                PopupEditState.select(ghost.popupId)
                ghost.dragging = true
            }
            onPositionChanged: function(mouse) {
                if (!pressed) return
                var p = mapToItem(ghost.canvas, mouse.x, mouse.y)
                ghost.dragTo(p.x, p.y)
            }
            onReleased: {
                ghost.dragging = false
                PopupEditState.dragEdge = ""
            }
        }
    }

    // ---- resize grips (only on the selected popup) -------------------------

    // Depth, on the edge facing the screen centre.
    Grip {
        visible: ghost.selected
        canvas: ghost.canvas
        vertical: !ghost.horizontal
        cursor: ghost.horizontal ? Qt.SizeVerCursor : Qt.SizeHorCursor
        x: ghost.edge === "left" ? ghost.width - width / 2
            : ghost.edge === "right" ? -width / 2 : (ghost.width - width) / 2
        y: ghost.edge === "top" ? ghost.height - height / 2
            : ghost.edge === "bottom" ? -height / 2 : (ghost.height - height) / 2
        onGrabbed: ghost.dragging = true
        onLetGo: ghost.dragging = false
        onMoved: function(px, py) { ghost.dragAcross(px, py) }
    }

    // Length: both ends, resizing symmetrically around the popup's centre.
    Repeater {
        model: 2
        delegate: Grip {
            required property int index
            visible: ghost.selected
            canvas: ghost.canvas
            vertical: ghost.horizontal
            cursor: ghost.horizontal ? Qt.SizeHorCursor : Qt.SizeVerCursor
            x: ghost.horizontal ? (index === 0 ? -width / 2 : ghost.width - width / 2) : (ghost.width - width) / 2
            y: ghost.horizontal ? (ghost.height - height) / 2 : (index === 0 ? -height / 2 : ghost.height - height / 2)
            onGrabbed: ghost.dragging = true
            onLetGo: ghost.dragging = false
            onMoved: function(px, py) { ghost.dragAlong(px, py) }
        }
    }

    component MiniChip: Rectangle {
        id: chip
        property string glyph: ""
        property string label: ""
        height: 22
        radius: 11
        width: chipRow.implicitWidth + 16
        color: Qt.rgba(1, 1, 1, 0.07)
        Row {
            id: chipRow
            anchors.centerIn: parent
            spacing: 5
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: chip.glyph
                color: Theme.accent
                font { family: Theme.fontIcon; pixelSize: 10 }
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: chip.label
                color: Theme.muted
                font { family: Theme.fontUi; pixelSize: 11 }
            }
        }
    }

    component Grip: Item {
        id: grip
        property Item canvas
        property bool vertical: false
        property int cursor: Qt.SizeHorCursor
        signal grabbed()
        signal letGo()
        signal moved(real x, real y)

        width: vertical ? 16 : 48
        height: vertical ? 48 : 16
        scale: hit.containsMouse || hit.pressed ? 1.18 : 1
        Behavior on scale { NumberAnimation { duration: Theme.reduceMotion ? 0 : 120; easing.type: Easing.OutCubic } }

        Rectangle {
            anchors.centerIn: parent
            width: grip.vertical ? 7 : 36
            height: grip.vertical ? 36 : 7
            radius: 3.5
            color: Theme.accent
            border.width: 2
            border.color: Theme.bg
        }
        MouseArea {
            id: hit
            anchors.fill: parent
            anchors.margins: -6
            hoverEnabled: true
            preventStealing: true
            cursorShape: grip.cursor
            onPressed: grip.grabbed()
            onReleased: grip.letGo()
            onPositionChanged: function(mouse) {
                if (!pressed) return
                var p = mapToItem(grip.canvas, mouse.x, mouse.y)
                grip.moved(p.x, p.y)
            }
        }
    }
}
