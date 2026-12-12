import QtQuick
import QtQuick.Shapes
import "shapes.js" as Shapes

// A Material 3 style shape that morphs smoothly when `shape` changes.
// Names: circle, square, pentagon, triangle, clover, oval, flower, sunny,
// cookie9, cookie12
Item {
    id: item

    property string shape: "circle"
    property color color: "white"

    property var fromRadii: Shapes.radii("circle")
    property var toRadii: Shapes.radii("circle")
    property real progress: 1
    property bool ready: false

    readonly property var points: {
        var radii = Shapes.mix(fromRadii, toRadii, progress)
        var half = Math.min(width, height) / 2
        var list = []
        for (var i = 0; i < radii.length; i++) {
            var a = i / radii.length * 2 * Math.PI - Math.PI / 2
            list.push(Qt.point(width / 2 + Math.cos(a) * radii[i] * half,
                               height / 2 + Math.sin(a) * radii[i] * half))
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
        duration: 350
        easing.type: Easing.OutBack
    }

    Behavior on color { ColorAnimation { duration: 180 } }

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: item.color
            strokeWidth: -1
            PathPolyline { path: item.points }
        }
    }
}
