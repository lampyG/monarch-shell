import QtQuick
import qs.theme

// Small helper: bind `target`, read `value`. Interruptible and motion-aware.
Item {
    id: root
    property real target: 1
    property int duration: Theme.durNormal
    property real value: root.target

    Behavior on value {
        NumberAnimation {
            duration: Theme.reduceMotion ? 0 : root.duration
            easing.type: Easing.OutCubic
        }
    }
}
