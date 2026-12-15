import QtQuick
import qs.theme
import qs.core
import qs.components
import qs.services

// Audio visualizer, cava style. Three looks, cycled from the widget editor:
// bars, a mirrored wave, or a shape that pulses to the beat.
Item {
    id: widget
    property bool editMode: false
    // Set by the desktop widget window so the look can be stored per widget.
    property string instanceId: ""

    readonly property var modes: ["bars", "wave", "pulse"]
    readonly property string mode: {
        var m = DesktopWidgetState.setting(widget.instanceId, "mode", "bars")
        return widget.modes.indexOf(m) >= 0 ? m : "bars"
    }
    // Wave direction: up (default), down, left or right. Cycled in the editor.
    readonly property var orientations: ["up", "left", "down", "right"]
    readonly property string flip: {
        var f = DesktopWidgetState.setting(widget.instanceId, "flip", "up")
        return widget.orientations.indexOf(f) >= 0 ? f : "up"
    }
    readonly property var bars: AudioVisualizerService.bars
    readonly property color accent: Theme.accent

    Component.onCompleted: AudioVisualizerService.acquire()
    Component.onDestruction: AudioVisualizerService.release()

    // Average the spectrum down (or up) to `n` values.
    function resample(src, n) {
        var out = []
        var len = src ? src.length : 0
        for (var i = 0; i < n; i++) {
            if (len === 0) { out.push(0); continue }
            var a = i * len / n
            var b = (i + 1) * len / n
            var from = Math.floor(a)
            var to = Math.max(from + 1, Math.ceil(b))
            var sum = 0
            var cnt = 0
            for (var j = from; j < to && j < len; j++) { sum += src[j]; cnt++ }
            out.push(cnt ? sum / cnt : 0)
        }
        return out
    }

    // ---- bars --------------------------------------------------------------
    Item {
        id: barsView
        visible: widget.mode === "bars"
        anchors.fill: parent

        // Scale with the widget instead of capping bar count: it can be resized
        // as large as the screen and the spectrum still fills the whole width.
        readonly property real barW: Math.max(3, width / 56)
        readonly property real gapW: barW * 0.4
        readonly property int count: Math.max(8,
            Math.floor((width + gapW) / (barW + gapW)))
        readonly property real usedW: count * (barW + gapW) - gapW
        readonly property var values: widget.resample(widget.bars, count)

        Repeater {
            model: barsView.visible ? barsView.count : 0
            delegate: Rectangle {
                required property int index
                readonly property real v: barsView.values[index] || 0
                width: barsView.barW
                // Monstercat style: mirror each bar around the centre line.
                height: Math.max(barsView.barW, v * barsView.height)
                x: (barsView.width - barsView.usedW) / 2 + index * (barsView.barW + barsView.gapW)
                y: (barsView.height - height) / 2
                radius: width / 2
                gradient: Gradient {
                    GradientStop {
                        position: 0
                        color: Qt.rgba(widget.accent.r, widget.accent.g, widget.accent.b, 0.35)
                    }
                    GradientStop {
                        position: 0.5
                        color: Qt.rgba(widget.accent.r, widget.accent.g, widget.accent.b, 1)
                    }
                    GradientStop {
                        position: 1
                        color: Qt.rgba(widget.accent.r, widget.accent.g, widget.accent.b, 0.35)
                    }
                }
            }
        }
    }

    // ---- wave --------------------------------------------------------------
    Canvas {
        id: waveView
        visible: widget.mode === "wave"
        anchors.fill: parent
        antialiasing: true

        // Local mirror of the setting so this Canvas gets a change handler.
        property string flip: widget.flip
        readonly property var values: widget.resample(widget.bars,
            Math.max(24, Math.min(192, Math.floor(width / 8))))
        onValuesChanged: if (visible) requestPaint()
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onVisibleChanged: if (visible) requestPaint()
        onFlipChanged: if (visible) requestPaint()

        onPaint: {
            var ctx = getContext("2d")
            ctx.reset()
            var w = width, h = height
            var flip = waveView.flip

            // Sideways directions reuse the same drawing in rotated space.
            if (flip === "left") {
                ctx.translate(0, h)
                ctx.rotate(-Math.PI / 2)
                w = height
                h = width
            } else if (flip === "right") {
                ctx.translate(w, 0)
                ctx.rotate(Math.PI / 2)
                w = height
                h = width
            }

            var n = values.length
            if (w < 4 || n < 3) return
            var step = w / (n - 1)
            var amp = h * 0.9
            var a = widget.accent
            var down = flip === "down"
            var baseline = down ? 0 : h

            // One side only: the curve rises (or falls) from the baseline.
            // Tapered ends make the shape read as a single ribbon.
            function edge(i) {
                var taper = Math.pow(Math.sin(Math.PI * i / (n - 1)), 0.6)
                var v = Math.max(1.5, values[i] * amp) * taper
                return down ? v : h - v
            }

            ctx.beginPath()
            ctx.moveTo(0, baseline)
            for (var i = 0; i < n; i++) ctx.lineTo(i * step, edge(i))
            ctx.lineTo(w, baseline)
            ctx.closePath()
            var fill = ctx.createLinearGradient(0, 0, 0, h)
            if (down) {
                fill.addColorStop(0, Qt.rgba(a.r, a.g, a.b, 0.9))
                fill.addColorStop(1, Qt.rgba(a.r, a.g, a.b, 0.15))
            } else {
                fill.addColorStop(0, Qt.rgba(a.r, a.g, a.b, 0.15))
                fill.addColorStop(1, Qt.rgba(a.r, a.g, a.b, 0.9))
            }
            ctx.fillStyle = fill
            ctx.fill()

            ctx.lineWidth = 2
            ctx.lineJoin = "round"
            ctx.strokeStyle = Qt.rgba(a.r, a.g, a.b, 1)
            ctx.beginPath()
            ctx.moveTo(0, edge(0))
            for (var j = 1; j < n; j++) ctx.lineTo(j * step, edge(j))
            ctx.stroke()
        }
    }

    // ---- pulse -------------------------------------------------------------
    Item {
        id: pulseView
        visible: widget.mode === "pulse"
        anchors.fill: parent

        readonly property real side: Math.min(width, height)
        readonly property var shapeNames: ["cookie12", "flower", "sunny", "cookie9"]
        // A new shape every eight beats; MaterialShape morphs between them.
        readonly property string shapeName: Theme.reduceMotion
            ? "cookie12"
            : shapeNames[Math.floor(AudioVisualizerService.beatCount / 8) % shapeNames.length]
        readonly property real bass: AudioVisualizerService.bass
        readonly property real pulse: AudioVisualizerService.pulse
        property real spin: 0

        NumberAnimation on spin {
            from: 0
            to: 360
            duration: 26000
            loops: Animation.Infinite
            running: pulseView.visible && !Theme.reduceMotion
        }

        // Outer ring: flashes outward on each beat.
        MaterialShape {
            anchors.centerIn: parent
            width: pulseView.side * 0.86
            height: width
            shape: pulseView.shapeName
            color: "transparent"
            borderWidth: 2
            borderColor: widget.accent
            scale: 0.82 + pulseView.pulse * 0.3 + pulseView.bass * 0.1
            opacity: 0.12 + pulseView.pulse * 0.5
            rotation: -pulseView.spin * 0.6
        }

        // Body: swells with the bass and kicks on the beat.
        MaterialShape {
            anchors.centerIn: parent
            width: pulseView.side * 0.62
            height: width
            shape: pulseView.shapeName
            color: Qt.rgba(widget.accent.r, widget.accent.g, widget.accent.b, 0.88)
            scale: 0.8 + pulseView.bass * 0.3 + pulseView.pulse * 0.22
            rotation: pulseView.spin
        }

        // Core: gives it depth and brightens on the beat.
        MaterialShape {
            anchors.centerIn: parent
            width: pulseView.side * 0.22
            height: width
            shape: "circle"
            color: Qt.rgba(Theme.bg.r, Theme.bg.g, Theme.bg.b, 0.75 - pulseView.pulse * 0.35)
            scale: 1 + pulseView.pulse * 0.5
        }
    }

    // ---- cava missing ------------------------------------------------------
    Column {
        visible: AudioVisualizerService.missing
        anchors.centerIn: parent
        spacing: 4
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "\uf028"
            color: Theme.muted
            font { family: Theme.fontIcon; pixelSize: 22 }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "Install cava to see audio"
            color: Theme.muted
            font { family: Theme.fontUi; pixelSize: Theme.sizeSmall }
        }
    }
}
