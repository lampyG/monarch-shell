pragma Singleton
import QtQuick
import Quickshell

// Named animation presets. Modules ask for a feel, never raw spring numbers.
Singleton {
    readonly property real jellySpring: 4.0
    readonly property real jellyDamping: 0.22
    readonly property real softSpring: 2.5
    readonly property real softDamping: 0.45
    readonly property real snappySpring: 5.0
    readonly property real snappyDamping: 0.60
    readonly property real fastSpring: 9.0
    readonly property real fastDamping: 0.80

    function spring(feel) {
        if (feel === "soft") return softSpring
        if (feel === "snappy") return snappySpring
        if (feel === "fast") return fastSpring
        return jellySpring
    }

    function damping(feel) {
        if (feel === "soft") return softDamping
        if (feel === "snappy") return snappyDamping
        if (feel === "fast") return fastDamping
        return jellyDamping
    }

    // Durations live in Theme.durFast / durNormal / durSlow.
}
