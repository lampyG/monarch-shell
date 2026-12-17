import QtQuick
import qs.theme

// Staggered cascade reveal: each target fades in and slides up from `distance`
// pixels, one after another. Pulse `trigger` to (re)play the entrance.
//
// Targets must expose a `riseY` real property wired to a Translate transform:
//     property real riseY: 0
//     transform: Translate { y: riseY }
// That keeps the slide out of layout managers (ColumnLayout/RowLayout), which
// own their children's x/y, while the transform is applied after layout.
Item {
    id: reveal

    property bool trigger: false
    property var targets: []
    property int step: 70
    property int duration: Theme.durNormal
    property real distance: 18

    Repeater {
        model: reveal.targets

        delegate: Item {
            id: stepper
            property Item target: modelData
            property int order: index

            SequentialAnimation {
                id: anim
                PauseAnimation { duration: order * reveal.step }
                ParallelAnimation {
                    NumberAnimation {
                        target: stepper.target
                        property: "opacity"
                        from: 0
                        to: 1
                        duration: reveal.duration
                        easing.type: Easing.OutCubic
                    }
                    NumberAnimation {
                        target: stepper.target
                        property: "riseY"
                        from: reveal.distance
                        to: 0
                        duration: reveal.duration
                        easing.type: Easing.OutQuint
                    }
                }
            }

            function play() {
                if (!stepper.target) return
                anim.stop()
                if (Theme.reduceMotion) {
                    stepper.target.opacity = 1
                    stepper.target.riseY = 0
                    return
                }
                stepper.target.opacity = 0
                stepper.target.riseY = reveal.distance
                anim.start()
            }

            Component.onCompleted: if (reveal.trigger) play()

            Connections {
                target: reveal
                function onTriggerChanged() {
                    if (reveal.trigger) play()
                }
            }
        }
    }
}
