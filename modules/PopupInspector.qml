import QtQuick
import QtQuick.Layouts
import qs.core
import "../core/MotionData.js" as MotionData
import qs.theme
import qs.components

// The floating control panel of the popup editor: pick a popup, then set where
// it docks, how big it is, how it behaves and which widgets it shows. Every
// change is applied and saved immediately. Drag the header to move it.
Rectangle {
    id: inspector
    property bool collapsed: false
    property real maxHeight: 640
    property real minX: 0
    property real minY: 0
    property real maxX: 0
    property real maxY: 0

    readonly property string pid: PopupEditState.selectedId
    readonly property var def: PopupConfig.def(pid)
    readonly property bool horizontal: PopupConfig.isHorizontal(pid)
    readonly property var lim: PopupConfig.limits(pid)
    readonly property var blockList: PopupConfig.blocks(pid)

    readonly property var edgeOptions: {
        var names = { top: "Top", bottom: "Bottom", left: "Left", right: "Right" }
        var out = []
        var list = def ? def.edges : []
        for (var i = 0; i < list.length; i++) out.push({ key: list[i], label: names[list[i]] })
        return out
    }
    readonly property var feelOptions: MotionData.feels

    width: 680
    implicitHeight: column.implicitHeight + 32
    height: Math.min(implicitHeight, maxHeight)
    radius: Theme.radiusL
    color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.97)
    border.width: 1
    border.color: Theme.borderSubtle
    clip: true
    Behavior on height { NumberAnimation { duration: Theme.reduceMotion ? 0 : 200; easing.type: Easing.OutCubic } }

    // Faint accent wash along the top so the panel reads as a tool, not a list.
    Rectangle {
        anchors { left: parent.left; right: parent.right; top: parent.top }
        height: 64
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.14) }
            GradientStop { position: 1; color: "transparent" }
        }
    }

    // Eat clicks so they never fall through to the canvas behind.
    MouseArea { anchors.fill: parent }

    ColumnLayout {
        id: column
        anchors.fill: parent
        anchors.margins: 16
        spacing: 12

        // ---- header (drag handle) ------------------------------------------
        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: 40

            MouseArea {
                anchors.fill: parent
                cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                drag.target: inspector
                drag.minimumX: inspector.minX
                drag.maximumX: inspector.maxX
                drag.minimumY: inspector.minY
                drag.maximumY: inspector.maxY
            }

            RowLayout {
                anchors.fill: parent
                spacing: 10

                MaterialShape {
                    Layout.preferredWidth: 36
                    Layout.preferredHeight: 36
                    shape: "cookie9"
                    color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.26)
                    Text {
                        anchors.centerIn: parent
                        text: "\uf2d0"
                        color: Theme.accent
                        font { family: Theme.fontIcon; pixelSize: 16 }
                    }
                }
                ColumnLayout {
                    spacing: 0
                    Text {
                        text: "Edit popups"
                        color: Theme.fg
                        font { family: Theme.fontUi; pixelSize: Theme.sizeHeading; weight: Font.DemiBold }
                    }
                    Text {
                        text: "Drag a popup to move it, drag its grips to resize."
                        color: Theme.muted
                        font { family: Theme.fontUi; pixelSize: Theme.sizeSmall }
                    }
                }
                Item { Layout.fillWidth: true }
                EditButton {
                    glyph: inspector.collapsed ? "\uf065" : "\uf066"
                    onClicked: inspector.collapsed = !inspector.collapsed
                }
                // Monarch Studio navigation: hop straight to the widget editor.
                EditButton {
                    glyph: "\uf009"
                    label: "Widgets"
                    onClicked: {
                        PopupEditState.exit()
                        DesktopWidgetState.enterEdit()
                    }
                }
                EditButton {
                    glyph: "\uf00c"
                    label: "Done"
                    selected: true
                    onClicked: PopupEditState.exit()
                }
            }
        }

        // ---- popup tabs ----------------------------------------------------
        RowLayout {
            Layout.fillWidth: true
            spacing: 6
            Repeater {
                model: PopupConfig.editable
                delegate: EditButton {
                    required property var modelData
                    glyph: modelData.glyph
                    label: modelData.name
                    selected: modelData.id === inspector.pid
                    onClicked: PopupEditState.select(modelData.id)
                }
            }
            Item { Layout.fillWidth: true }
        }

        // ---- settings for the selected popup -------------------------------
        Flickable {
            id: flick
            visible: !inspector.collapsed
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredHeight: Math.min(body.implicitHeight, 420)
            contentHeight: body.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            ColumnLayout {
                id: body
                width: flick.width
                spacing: 14

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 24

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        Layout.alignment: Qt.AlignTop
                        spacing: 6

                        SectionLabel { text: "POSITION" }
                        SettingsChoice {
                            Layout.fillWidth: true
                            options: inspector.edgeOptions
                            current: PopupConfig.get(inspector.pid, "edge")
                            onPicked: function(key) { PopupConfig.patch(inspector.pid, { edge: key }) }
                        }
                        SettingsSlider {
                            Layout.fillWidth: true
                            label: "Along the edge"
                            value: PopupConfig.get(inspector.pid, "ratio")
                            from: 0.08
                            to: 0.92
                            percent: true
                            onMoved: function(v) { PopupConfig.patch(inspector.pid, { ratio: v }) }
                        }

                        SectionLabel { text: "SIZE"; Layout.topMargin: 6 }
                        SettingsSlider {
                            Layout.fillWidth: true
                            label: inspector.horizontal ? "Width" : "Height"
                            value: PopupConfig.get(inspector.pid, "along")
                            from: inspector.lim.alongMin
                            to: inspector.lim.alongMax
                            suffix: "px"
                            onMoved: function(v) { PopupConfig.patch(inspector.pid, { along: Math.round(v) }) }
                        }
                        SettingsSlider {
                            Layout.fillWidth: true
                            label: inspector.horizontal ? "Height" : "Width"
                            value: PopupConfig.get(inspector.pid, "across")
                            from: inspector.lim.acrossMin
                            to: inspector.lim.acrossMax
                            suffix: "px"
                            onMoved: function(v) { PopupConfig.patch(inspector.pid, { across: Math.round(v) }) }
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        Layout.alignment: Qt.AlignTop
                        spacing: 2

                        SectionLabel { text: "BEHAVIOUR" }
                        SettingsToggle {
                            Layout.fillWidth: true
                            label: "Enabled"
                            detail: "Off hides it completely"
                            checked: PopupConfig.get(inspector.pid, "enabled")
                            onToggled: PopupConfig.patch(inspector.pid, { enabled: !PopupConfig.get(inspector.pid, "enabled") })
                        }
                        SettingsToggle {
                            Layout.fillWidth: true
                            label: "Open on hover"
                            detail: "Reveal at its screen edge"
                            checked: PopupConfig.get(inspector.pid, "hoverReveal")
                            onToggled: PopupConfig.patch(inspector.pid, { hoverReveal: !PopupConfig.get(inspector.pid, "hoverReveal") })
                        }
                        SettingsToggle {
                            Layout.fillWidth: true
                            label: "Close on leave"
                            detail: "Shut when the pointer moves away"
                            checked: PopupConfig.get(inspector.pid, "autoClose")
                            onToggled: PopupConfig.patch(inspector.pid, { autoClose: !PopupConfig.get(inspector.pid, "autoClose") })
                        }

                        SectionLabel { text: "SPRING FEEL"; Layout.topMargin: 8 }
                        SettingsChoice {
                            Layout.fillWidth: true
                            Layout.topMargin: 4
                            options: inspector.feelOptions
                            current: PopupConfig.get(inspector.pid, "feel")
                            onPicked: function(key) { PopupConfig.patch(inspector.pid, { feel: key }) }
                        }
                        Text {
                            visible: Theme.popupCurve !== "default"
                            Layout.fillWidth: true
                            Layout.topMargin: 2
                            text: "The popup curve in Settings overrides this."
                            wrapMode: Text.Wrap
                            color: Theme.muted
                            font { family: Theme.fontUi; pixelSize: Theme.sizeSmall }
                        }
                    }
                }

                // ---- widgets ----------------------------------------------
                SectionLabel { text: "WIDGETS" }
                Text {
                    visible: inspector.blockList.length === 0
                    Layout.fillWidth: true
                    text: "This popup has no widgets to arrange."
                    color: Theme.muted
                    font { family: Theme.fontUi; pixelSize: Theme.sizeSmall }
                }
                GridLayout {
                    Layout.fillWidth: true
                    columns: 2
                    columnSpacing: 8
                    rowSpacing: 8
                    Repeater {
                        model: inspector.blockList
                        delegate: BlockRow {
                            required property var modelData
                            required property int index
                            readonly property var info: PopupConfig.blockDef(inspector.pid, modelData.key)
                            glyph: info ? info.glyph : ""
                            label: info ? info.label : modelData.key
                            isOn: modelData.on
                            canUp: index > 0
                            canDown: index < inspector.blockList.length - 1
                            onToggled: PopupConfig.setBlock(inspector.pid, modelData.key, !modelData.on)
                            onUp: PopupConfig.moveBlock(inspector.pid, modelData.key, -1)
                            onDown: PopupConfig.moveBlock(inspector.pid, modelData.key, 1)
                        }
                    }
                }
            }
        }

        // ---- footer ----------------------------------------------------------
        RowLayout {
            visible: !inspector.collapsed
            Layout.fillWidth: true
            spacing: 8
            EditButton {
                glyph: "\uf0e2"
                label: "Reset this popup"
                onClicked: PopupConfig.reset(inspector.pid)
            }
            EditButton {
                glyph: "\uf021"
                label: "Reset all"
                onClicked: PopupConfig.resetAll()
            }
            Item { Layout.fillWidth: true }
            Text {
                text: "Changes save automatically"
                color: Theme.muted
                font { family: Theme.fontUi; pixelSize: Theme.sizeSmall }
            }
        }
    }

    component SectionLabel: Text {
        color: Theme.muted
        font { family: Theme.fontUi; pixelSize: Theme.sizeSmall; letterSpacing: 1 }
    }

    // One widget of the selected popup: shown/hidden and its place in the order.
    component BlockRow: Rectangle {
        id: row
        property string glyph: ""
        property string label: ""
        property bool isOn: true
        property bool canUp: true
        property bool canDown: true
        signal toggled()
        signal up()
        signal down()

        Layout.fillWidth: true
        Layout.preferredWidth: 1
        implicitHeight: 42
        radius: 14
        color: row.isOn ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.1) : Qt.rgba(1, 1, 1, 0.04)
        border.width: 1
        border.color: row.isOn ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.28) : "transparent"
        Behavior on color { ColorAnimation { duration: Theme.reduceMotion ? 0 : 140 } }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 8
            anchors.rightMargin: 6
            spacing: 6

            MaterialShape {
                Layout.preferredWidth: 28
                Layout.preferredHeight: 28
                shape: row.isOn ? "cookie9" : "circle"
                color: row.isOn ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.24) : Qt.rgba(1, 1, 1, 0.06)
                Text {
                    anchors.centerIn: parent
                    text: row.glyph
                    color: row.isOn ? Theme.accent : Theme.muted
                    font { family: Theme.fontIcon; pixelSize: 12 }
                }
            }
            Text {
                Layout.fillWidth: true
                text: row.label
                elide: Text.ElideRight
                color: row.isOn ? Theme.fg : Theme.muted
                font { family: Theme.fontUi; pixelSize: Theme.sizeBody - 1 }
            }
            EditButton {
                glyph: "\uf062"
                opacity: row.canUp ? 1 : 0.25
                onClicked: if (row.canUp) row.up()
            }
            EditButton {
                glyph: "\uf063"
                opacity: row.canDown ? 1 : 0.25
                onClicked: if (row.canDown) row.down()
            }
            SettingsToggle {
                Layout.preferredWidth: 48
                Layout.preferredHeight: 28
                checked: row.isOn
                onToggled: row.toggled()
            }
        }
    }
}
