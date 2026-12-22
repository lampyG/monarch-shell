import QtQuick
import qs.core
import qs.theme
import qs.components

// Basic live editing of the shared design tokens (a full Theme Studio comes
// in a later phase). Every control writes through Settings.set(), which Theme
// and the shaders already observe, so each surface previews changes at once.
// While the widget editor is open the changes sit inside a Settings
// transaction: Done keeps them, Close restores the previous values.
StudioPanel {
    id: panel
    title: "Theme"
    closable: true

    readonly property var swatches: ["#9bb4ff", "#38bdf8", "#facc15", "#ff6b7a", "#7ee0a2", "#c084fc"]

    function resetTokens() {
        Settings.set("frameThickness", 12)
        Settings.set("frameRounding", 34)
        Settings.set("gap", 38)
        Settings.set("flare", 46)
        Settings.set("shellTransparency", 0)
        Settings.set("materialShapes", true)
        Settings.set("hideContour", false)
        Settings.set("reduceMotion", false)
    }

    Flickable {
        id: scroller
        anchors.fill: parent
        contentWidth: width
        contentHeight: column.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: column
            width: scroller.width
            spacing: Theme.unit * 2

            Text {
                width: parent.width
                text: "Previews apply live. Done keeps them, Close restores the previous look."
                wrapMode: Text.WordWrap
                color: Theme.muted
                font { family: Theme.fontUi; pixelSize: Theme.sizeSmall }
            }

            SettingsChoice {
                width: parent.width
                options: [{ key: "monarch", label: "Monarch" }, { key: "glass", label: "Glass" }]
                current: Settings.data.theme
                onPicked: function(key) { Settings.set("theme", key) }
            }

            Row {
                spacing: Theme.unit * 2
                visible: !Matugen.available
                Repeater {
                    model: panel.swatches
                    delegate: Item {
                        required property string modelData
                        width: 28
                        height: 28
                        MaterialShape {
                            anchors.fill: parent
                            shape: "circle"
                            color: modelData
                            borderWidth: modelData === Settings.data.accent ? 2 : 0
                            borderColor: Theme.fg
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Settings.set("accent", modelData)
                        }
                    }
                }
            }
            Text {
                width: parent.width
                visible: Matugen.available
                text: "Accent follows the wallpaper (Matugen)."
                color: Theme.muted
                font { family: Theme.fontUi; pixelSize: Theme.sizeSmall }
            }

            SettingsSlider {
                width: parent.width
                label: "Transparency"
                percent: true
                value: Settings.data.shellTransparency
                onMoved: function(v) { Settings.set("shellTransparency", v) }
            }
            SettingsSlider {
                width: parent.width
                label: "Frame thickness"
                from: 4
                to: 40
                suffix: "px"
                value: Settings.data.frameThickness
                onMoved: function(v) { Settings.set("frameThickness", v) }
            }
            SettingsSlider {
                width: parent.width
                label: "Frame rounding"
                from: 0
                to: 120
                suffix: "px"
                value: Settings.data.frameRounding
                onMoved: function(v) { Settings.set("frameRounding", v) }
            }
            SettingsSlider {
                width: parent.width
                label: "Popup gap"
                from: 0
                to: 120
                suffix: "px"
                value: Settings.data.gap
                onMoved: function(v) { Settings.set("gap", v) }
            }
            SettingsSlider {
                width: parent.width
                label: "Popup flare"
                from: 0
                to: 120
                suffix: "px"
                value: Settings.data.flare
                onMoved: function(v) { Settings.set("flare", v) }
            }
            SettingsToggle {
                width: parent.width
                label: "Material shapes"
                checked: Settings.data.materialShapes
                onToggled: Settings.set("materialShapes", !Settings.data.materialShapes)
            }
            SettingsToggle {
                width: parent.width
                label: "Reduce motion"
                checked: Settings.data.reduceMotion
                onToggled: Settings.set("reduceMotion", !Settings.data.reduceMotion)
            }

            EditButton {
                glyph: "\uf0e2"
                label: "Reset tokens"
                onClicked: panel.resetTokens()
            }
            Item { width: 1; height: Theme.unit }
        }
    }
}
