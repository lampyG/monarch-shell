import QtQuick
import QtQuick.Shapes
import qs.theme
import "shapes.js" as Shapes

// A Material 3 style shape that morphs smoothly when `shape` changes.
// Names: circle, square, rounded, pentagon, triangle, clover, oval, flower,
// sunny, cookie9, cookie12
//
// By default the shape is inscribed in the largest centred square. Set
// `stretch: true` to fill a non-square box instead (cards, wide buttons).
// With `Settings.materialShapes` off it renders a plain rounded rectangle.
Item {
    id: item

    property string shape: "circle"
    property color color: "white"
    property color borderColor: "transparent"
    property real borderWidth: 0
    property bool stretch: false
    // Corner radius used when a stretched "rounded"/"square" fills a box.
    property real cornerRadius: 12
    // Stretched over a wide box the radial shapes bulge into ovals, so those
    // two names become true rounded rectangles (text boxes, rows, cards).
    readonly property bool rectangular: stretch && (shape === "rounded" || shape === "square")
    property int morphDuration: Theme.reduceMotion ? 0 : 350

    property var fromRadii: Shapes.radii("circle")
    property var toRadii: Shapes.radii("circle")
    property real progress: 1
    property bool ready: false

    readonly property var points: {
        var radii = Shapes.mix(fromRadii, toRadii, progress)
        var inset = item.borderWidth / 2
        var halfX = Math.max(0, (item.stretch ? item.width : Math.min(item.width, item.height)) / 2 - inset)
        var halfY = Math.max(0, (item.stretch ? item.height : Math.min(item.width, item.height)) / 2 - inset)
        var list = []
        for (var i = 0; i < radii.length; i++) {
            var a = i / radii.length * 2 * Math.PI - Math.PI / 2
            list.push(Qt.point(item.width / 2 + Math.cos(a) * radii[i] * halfX,
                               item.height / 2 + Math.sin(a) * radii[i] * halfY))
        }
        list.push(list[0])
        return list
    }

    Component.onCompleted: {
        fromRadii = Shapes.radii(shape)
        toRadii = fromRadii
        ready = true
    }

    onShapeChanged: {
        if (!ready) return
        var now = Shapes.mix(fromRadii, toRadii, progress)
        morph.stop()
        if (morphDuration <= 0) {
            fromRadii = Shapes.radii(shape)
            toRadii = fromRadii
            progress = 1
            return
        }
        fromRadii = now
        progress = 0
        toRadii = Shapes.radii(shape)
        morph.start()
    }

    NumberAnimation {
        id: morph
        target: item
        property: "progress"
        from: 0
        to: 1
        duration: item.morphDuration
        easing.type: Easing.OutBack
    }

    Behavior on color { ColorAnimation { duration: Theme.reduceMotion ? 0 : 180 } }

    Shape {
        anchors.fill: parent
        visible: Theme.materialShapes && !item.rectangular
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: item.color
            strokeColor: item.borderColor
            strokeWidth: item.borderWidth > 0 ? item.borderWidth : -1
            PathPolyline { path: item.points }
        }
    }

    // Fallback when material shapes are switched off.
    Rectangle {
        anchors.fill: parent
        visible: !Theme.materialShapes || item.rectangular
        color: item.color
        radius: item.rectangular ? Math.min(item.cornerRadius, Math.min(width, height) / 2)
            : item.shape === "circle" ? Math.min(width, height) / 2 : Math.min(width, height) * 0.3
        border.width: item.borderWidth
        border.color: item.borderColor
    }
}
