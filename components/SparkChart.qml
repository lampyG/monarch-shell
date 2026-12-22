import QtQuick
import qs.theme

// Small history chart. `series` is a list of { values: [0..1, ...], color }
// drawn left to right with the newest sample on the right edge, each ending
// in a dot. The first series also gets a soft fill underneath.
Item {
    id: root
    property var series: []
    property int capacity: 48

    onSeriesChanged: canvas.requestPaint()
    onCapacityChanged: canvas.requestPaint()

    Canvas {
        id: canvas
        anchors.fill: parent
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()

        onPaint: {
            var ctx = getContext("2d")
            ctx.reset()
            var w = width
            var h = height
            if (w <= 0 || h <= 0) return
            var pad = 6
            var top = pad
            var bottom = h - pad
            var step = (w - pad * 2) / Math.max(1, root.capacity - 1)

            // Guide lines at 100 %, 50 % and 0 %.
            ctx.lineWidth = 1
            ctx.strokeStyle = Qt.rgba(1, 1, 1, 0.07)
            for (var g = 0; g < 3; g++) {
                var gy = Math.round(top + (bottom - top) * g / 2) + 0.5
                ctx.beginPath()
                ctx.moveTo(0, gy)
                ctx.lineTo(w, gy)
                ctx.stroke()
            }

            ctx.lineJoin = "round"
            ctx.lineCap = "round"
            for (var si = 0; si < root.series.length; si++) {
                var s = root.series[si]
                var v = s && s.values ? s.values : []
                var n = v.length
                if (n < 2) continue
                var x0 = w - pad - (n - 1) * step
                var lastX = 0
                var lastY = 0

                ctx.beginPath()
                for (var i = 0; i < n; i++) {
                    var x = x0 + i * step
                    var y = bottom - (bottom - top) * Math.max(0, Math.min(1, v[i]))
                    if (i === 0) ctx.moveTo(x, y)
                    else ctx.lineTo(x, y)
                    lastX = x
                    lastY = y
                }
                if (si === 0) {
                    ctx.save()
                    ctx.lineTo(lastX, bottom)
                    ctx.lineTo(x0, bottom)
                    ctx.closePath()
                    ctx.fillStyle = Qt.rgba(s.color.r, s.color.g, s.color.b, 0.14)
                    ctx.fill()
                    ctx.restore()
                    // The fill closed the path; draw the line again on its own.
                    ctx.beginPath()
                    for (var j = 0; j < n; j++) {
                        var xx = x0 + j * step
                        var yy = bottom - (bottom - top) * Math.max(0, Math.min(1, v[j]))
                        if (j === 0) ctx.moveTo(xx, yy)
                        else ctx.lineTo(xx, yy)
                    }
                }
                ctx.lineWidth = 2
                ctx.strokeStyle = s.color
                ctx.stroke()

                ctx.beginPath()
                ctx.arc(lastX, lastY, 3.5, 0, Math.PI * 2)
                ctx.fillStyle = s.color
                ctx.fill()
            }
        }
    }
}
