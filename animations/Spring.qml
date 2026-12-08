import QtQuick
import qs.theme

// A spring-driven scalar. Bind `goal` to a boolean state; read `value`.
// Overshoot past 1 is intentional (jelly), undershoot below 0 is clamped by callers.
Item {
    id: root
    property real goal: 0
    property string feel: "jelly"
    property bool enabled: !Theme.reduceMotion
    property real value: 0

    onGoalChanged: {
        if (!root.enabled) root.value = root.goal
    }
    onEnabledChanged: {
        if (!root.enabled) root.value = root.goal
    }

    SpringAnimation on value {
        to: root.goal
        spring: Motion.spring(root.feel)
        damping: Motion.damping(root.feel)
        epsilon: 0.008
        enabled: root.enabled
    }
}
