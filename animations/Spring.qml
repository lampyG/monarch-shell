import QtQuick
import qs.theme

// A spring-driven scalar. Bind `goal` to a boolean state; read `value`.
// Overshoot past 1 is intentional (jelly), undershoot below 0 is clamped by callers.
Item {
    id: root
    property real goal: 0
    property string feel: "jelly"
    property bool animated: !Theme.reduceMotion
    property real value: 0

    onGoalChanged: root.value = root.goal
    onAnimatedChanged: {
        if (!root.animated) root.value = root.goal
    }

    Behavior on value {
        enabled: root.animated
        SpringAnimation {
            spring: Motion.spring(root.feel)
            damping: Motion.damping(root.feel)
            epsilon: 0.008
        }
    }
}
