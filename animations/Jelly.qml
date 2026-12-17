import QtQuick
import qs.theme
import qs.core

// Squash-and-stretch wobble for popups. Read `squish`:
//   > 0  squashed: flatter toward its edge, wider along it
//   < 0  stretched: longer away from its edge, narrower along it
// It is a damped spring around 0 that gets "kicked" on open, landing and close.
Item {
    id: root
    property bool open: false
    property real value: 0            // the popup's opening progress, 0..1
    property real squish: 0

    // Tuning.
    // Speed and wobble come from Settings > Bounce.
    readonly property real tempo: Settings.data.bounceSpeed
    readonly property real stiffness: 400 * root.tempo * root.tempo
    readonly property real damping: (20 - 18 * Settings.data.bounceWobble) * root.tempo
    property real takeoffKick: 12     // stretch as it leaves the edge
    property real landingKick: 30     // squash when it arrives
    property real closeKick: 26       // squash before it goes back

    property real speed: 0
    property bool landing: false

    function kick(v) {
        if (Theme.reduceMotion) return
        root.speed = v * root.tempo
        ticker.running = true
    }

    onOpenChanged: {
        root.landing = root.open
        root.kick(root.open ? -root.takeoffKick : root.closeKick)
    }

    onValueChanged: {
        if (root.landing && root.value >= 0.85) {
            root.landing = false
            root.kick(root.landingKick)
        }
    }

    FrameAnimation {
        id: ticker
        onTriggered: {
            // Small fixed steps keep the spring stable if a frame is late.
            var left = Math.min(frameTime, 0.05)
            while (left > 0) {
                var dt = Math.min(left, 0.004)
                root.speed += (-root.stiffness * root.squish - root.damping * root.speed) * dt
                root.squish += root.speed * dt
                left -= dt
            }
            if (Math.abs(root.squish) < 0.003 && Math.abs(root.speed) < 0.05) {
                root.squish = 0
                root.speed = 0
                running = false
            }
        }
    }
}
