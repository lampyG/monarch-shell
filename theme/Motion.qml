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

    // Popup open/close curves offered in Settings. "default" keeps each popup's
    // own spring feel; the other springs force one feel on every popup; the
    // easing curves use a fixed duration (Theme.popupDuration) instead.
    readonly property var curves: [
        { key: "default",   label: "Per popup",  spring: true },
        { key: "jelly",     label: "Jelly",      spring: true },
        { key: "soft",      label: "Soft",       spring: true },
        { key: "snappy",    label: "Snappy",     spring: true },
        { key: "fast",      label: "Fast",       spring: true },
        { key: "smooth",    label: "Smooth",     spring: false },
        { key: "easeInOut", label: "Ease in-out", spring: false },
        { key: "overshoot", label: "Overshoot",  spring: false },
        { key: "bounce",    label: "Bounce",     spring: false },
        { key: "linear",    label: "Linear",     spring: false }
    ]

    function isSpringCurve(curve) {
        for (var i = 0; i < curves.length; i++)
            if (curves[i].key === curve) return curves[i].spring
        return true
    }

    // Spring feel to use for a popup, given the chosen curve.
    function feelFor(curve, popupFeel) {
        return curve === "default" ? popupFeel : curve
    }

    function easing(curve) {
        if (curve === "easeInOut") return Easing.InOutCubic
        if (curve === "overshoot") return Easing.OutBack
        if (curve === "bounce") return Easing.OutBounce
        if (curve === "linear") return Easing.Linear
        return Easing.OutCubic
    }

    // Durations live in Theme.durFast / durNormal / durSlow.
}
