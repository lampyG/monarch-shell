import QtQuick
import qs.theme

// A scalar driven by a boolean `goal`; read `value`. By default it is a spring
// (overshoot past 1 is intentional for jelly; callers clamp undershoot). The
// curve chosen in Settings can swap that for a fixed-duration easing curve.
Item {
    id: root
    property real goal: 0
    property string feel: "jelly"
    property bool animated: !Theme.reduceMotion

    readonly property bool useSpring: Motion.isSpringCurve(Theme.popupCurve)
    readonly property string activeFeel: Motion.feelFor(Theme.popupCurve, root.feel)

    // Both drivers follow the goal; only the active one animates, the other
    // jumps. `value` reads whichever is active, so switching curves in
    // Settings applies from the next open/close.
    property real springValue: root.goal
    property real easeValue: root.goal
    readonly property real value: root.useSpring ? root.springValue : root.easeValue

    onGoalChanged: {
        root.springValue = root.goal
        root.easeValue = root.goal
    }
    onAnimatedChanged: {
        if (!root.animated) {
            root.springValue = root.goal
            root.easeValue = root.goal
        }
    }

    Behavior on springValue {
        enabled: root.animated && root.useSpring
        SpringAnimation {
            spring: Motion.spring(root.activeFeel)
            damping: Motion.damping(root.activeFeel)
            epsilon: 0.008
        }
    }

    Behavior on easeValue {
        enabled: root.animated && !root.useSpring
        NumberAnimation {
            duration: Theme.popupDuration
            easing.type: Motion.easing(Theme.popupCurve)
        }
    }
}
