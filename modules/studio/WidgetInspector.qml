import QtQuick
import Quickshell
import qs.core
import qs.theme
import qs.components
import "../../core/WidgetSchema.js" as WidgetSchema

// Properties of the selected desktop widget: exact position and size, monitor,
// appearance, and the widget's own settings generated from its schema in
// WidgetRegistry. All edits go through DesktopWidgetState, so they are part of
// the draft and can be undone.
StudioPanel {
    id: inspector
    required property var screenInfo
    property string instanceId: ""

    // Fresh objects on each change so bindings re-evaluate while dragging.
    readonly property var item: {
        var it = DesktopWidgetState.get(instanceId)
        return it ? { widgetId: it.widgetId, screen: it.screen, x: it.x, y: it.y, w: it.w, h: it.h } : null
    }
    readonly property string widgetId: item ? item.widgetId : ""
    readonly property var definition: WidgetRegistry.definition(widgetId)
    readonly property var schema: WidgetRegistry.schema(widgetId)
    readonly property bool bare: WidgetRegistry.bare(widgetId)

    title: definition ? definition.name : "Widget"

    function px(v, size) { return Math.round(v * size) }

    function placeField(field, value) {
        if (!item) return
        var sw = inspector.screenInfo.width, sh = inspector.screenInfo.height
        var r = { x: px(item.x, sw), y: px(item.y, sh), w: item.w, h: item.h }
        r[field] = value
        DesktopWidgetState.place(instanceId, r, sw, sh)
    }

    function screenOptions() {
        var names = DesktopWidgetState.screenNames()
        var out = []
        for (var i = 0; i < names.length; i++) out.push({ key: names[i], label: names[i] })
        return out
    }

    function shapeOptions() {
        var out = []
        for (var i = 0; i < DesktopWidgetState.shapes.length; i++)
            out.push({ key: DesktopWidgetState.shapes[i], label: DesktopWidgetState.shapes[i] })
        return out
    }

    function choiceOptions(field) {
        var out = []
        for (var i = 0; i < field.options.length; i++)
            out.push({ key: field.options[i].value, label: field.options[i].label || field.options[i].value })
        return out
    }

    function valueOf(field) {
        return DesktopWidgetState.setting(instanceId, field.key, field.default)
    }

    // Fields can depend on other fields, e.g. line width only when not filled.
    function fieldShown(field) {
        var values = {}
        for (var i = 0; i < schema.length; i++) values[schema[i].key] = valueOf(schema[i])
        return WidgetSchema.shown(schema, values, field)
    }

    // Small labelled integer input used for X / Y / W / H.
    component NumberField: Item {
        id: nf
        property string label: ""
        property int value: 0
        signal committed(int number)

        implicitHeight: 50
        Text {
            id: nfLabel
            text: nf.label
            color: Theme.muted
            font { family: Theme.fontUi; pixelSize: Theme.sizeSmall }
        }
        Rectangle {
            anchors { top: nfLabel.bottom; topMargin: 2; left: parent.left; right: parent.right }
            height: 28
            radius: Theme.radiusS
            color: Qt.rgba(Theme.bg.r, Theme.bg.g, Theme.bg.b, 0.7)
            border.width: 1
            border.color: input.activeFocus ? Theme.accentBorder : Theme.borderSubtle
            TextInput {
                id: input
                anchors { fill: parent; leftMargin: 8; rightMargin: 8 }
                verticalAlignment: TextInput.AlignVCenter
                text: String(nf.value)
                color: Theme.fg
                selectByMouse: true
                clip: true
                validator: IntValidator { bottom: -99999; top: 99999 }
                font { family: Theme.fontMono; pixelSize: Theme.sizeSmall + 1 }
                onEditingFinished: {
                    var n = parseInt(text)
                    if (!isNaN(n)) nf.committed(n)
                    text = Qt.binding(function() { return String(nf.value) })
                }
            }
        }
    }

    component SectionLabel: Text {
        color: Theme.muted
        font { family: Theme.fontUi; pixelSize: Theme.sizeSmall; letterSpacing: 1 }
    }

    Flickable {
        id: scroller
        anchors.fill: parent
        contentWidth: width
        contentHeight: content.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: content
            width: scroller.width
            spacing: Theme.unit * 2

            SectionLabel { text: "POSITION & SIZE" }

            Grid {
                width: parent.width
                columns: 2
                columnSpacing: Theme.unit * 2
                rowSpacing: 0
                NumberField {
                    width: (parent.width - Theme.unit * 2) / 2
                    label: "X"
                    value: inspector.item ? inspector.px(inspector.item.x, inspector.screenInfo.width) : 0
                    onCommitted: function(n) { inspector.placeField("x", n) }
                }
                NumberField {
                    width: (parent.width - Theme.unit * 2) / 2
                    label: "Y"
                    value: inspector.item ? inspector.px(inspector.item.y, inspector.screenInfo.height) : 0
                    onCommitted: function(n) { inspector.placeField("y", n) }
                }
                NumberField {
                    width: (parent.width - Theme.unit * 2) / 2
                    label: "Width"
                    value: inspector.item ? Math.round(inspector.item.w) : 0
                    onCommitted: function(n) { inspector.placeField("w", n) }
                }
                NumberField {
                    width: (parent.width - Theme.unit * 2) / 2
                    label: "Height"
                    value: inspector.item ? Math.round(inspector.item.h) : 0
                    onCommitted: function(n) { inspector.placeField("h", n) }
                }
            }

            SectionLabel { text: "MONITOR"; visible: Quickshell.screens.length > 1 }
            SettingsChoice {
                width: parent.width
                visible: Quickshell.screens.length > 1
                options: inspector.screenOptions()
                current: inspector.item ? inspector.item.screen : ""
                onPicked: function(key) { DesktopWidgetState.moveToScreen(inspector.instanceId, key) }
            }

            SectionLabel { text: "APPEARANCE"; visible: !inspector.bare }
            SettingsToggle {
                width: parent.width
                visible: !inspector.bare
                label: "Background"
                checked: DesktopWidgetState.backgroundVisible(inspector.instanceId)
                onToggled: DesktopWidgetState.toggleBackground(inspector.instanceId)
            }
            SettingsChoice {
                width: parent.width
                visible: DesktopWidgetState.backgroundVisible(inspector.instanceId)
                options: inspector.shapeOptions()
                current: DesktopWidgetState.shapeFor(inspector.instanceId)
                onPicked: function(key) { DesktopWidgetState.setSetting(inspector.instanceId, "shape", key) }
            }
            SettingsToggle {
                width: parent.width
                visible: !inspector.bare
                label: "Pulse on beat"
                checked: DesktopWidgetState.pulseFor(inspector.instanceId)
                onToggled: DesktopWidgetState.setSetting(inspector.instanceId, "pulse", !checked)
            }
            SettingsChoice {
                width: parent.width
                visible: DesktopWidgetState.canSpin(inspector.instanceId)
                options: DesktopWidgetState.spinModes
                current: DesktopWidgetState.spinModeFor(inspector.instanceId)
                onPicked: function(key) { DesktopWidgetState.setSetting(inspector.instanceId, "spin", key) }
            }
            SettingsSlider {
                width: parent.width
                visible: DesktopWidgetState.canSpin(inspector.instanceId)
                    && DesktopWidgetState.spinModeFor(inspector.instanceId) === "spin"
                label: "Spin speed"
                suffix: "rpm"
                from: 1
                to: 60
                value: DesktopWidgetState.spinSpeedFor(inspector.instanceId)
                onMoved: function(v) {
                    DesktopWidgetState.setSetting(inspector.instanceId, "spinSpeed", Math.round(v))
                }
            }

            SectionLabel { text: "LAYER (RAISED WIDGETS ARE CLICK-THROUGH)" }
            SettingsChoice {
                width: parent.width
                options: DesktopWidgetState.layers
                current: DesktopWidgetState.layerFor(inspector.instanceId)
                onPicked: function(key) { DesktopWidgetState.setSetting(inspector.instanceId, "layer", key) }
            }

            // Schemas with their own section headings don't need this one.
            SectionLabel { text: "WIDGET SETTINGS"; visible: inspector.schema.length > 0 && !inspector.schema[0].section }

            Repeater {
                model: ScriptModel { values: inspector.schema }
                delegate: Column {
                    id: entry
                    required property var modelData
                    width: content.width
                    spacing: Theme.unit * 2
                    visible: inspector.fieldShown(modelData)

                    SectionLabel {
                        text: entry.modelData.section || ""
                        visible: text !== ""
                    }
                    Loader {
                        id: row
                        readonly property var modelData: entry.modelData
                        width: parent.width
                        sourceComponent: modelData.type === "bool" ? boolField
                            : modelData.type === "shape" ? shapeField
                            : modelData.type === "color" ? colorField
                            : modelData.type === "choice" ? choiceField
                            : modelData.type === "number" ? numberField
                            : textField

                        Component {
                            id: shapeField
                            ShapePicker {
                                current: String(inspector.valueOf(row.modelData))
                                onPicked: function(key) {
                                    DesktopWidgetState.setSetting(inspector.instanceId, row.modelData.key, key)
                                }
                            }
                        }
                        Component {
                            id: colorField
                            Column {
                                spacing: Theme.unit
                                Text {
                                    text: row.modelData.label
                                    color: Theme.fg
                                    font { family: Theme.fontUi; pixelSize: Theme.sizeBody }
                                }
                                ColorPicker {
                                    width: parent.width
                                    current: String(inspector.valueOf(row.modelData))
                                    onPicked: function(value) {
                                        DesktopWidgetState.setSetting(inspector.instanceId, row.modelData.key, value)
                                    }
                                }
                            }
                        }
                        Component {
                            id: boolField
                            SettingsToggle {
                                label: row.modelData.label
                                checked: inspector.valueOf(row.modelData) !== false
                                onToggled: DesktopWidgetState.setSetting(inspector.instanceId, row.modelData.key, !checked)
                            }
                        }
                        Component {
                            id: choiceField
                            Column {
                                spacing: Theme.unit
                                Text {
                                    text: row.modelData.label
                                    color: Theme.fg
                                    font { family: Theme.fontUi; pixelSize: Theme.sizeBody }
                                }
                                SettingsChoice {
                                    width: parent.width
                                    options: inspector.choiceOptions(row.modelData)
                                    current: String(inspector.valueOf(row.modelData))
                                    onPicked: function(key) {
                                        DesktopWidgetState.setSetting(inspector.instanceId, row.modelData.key, key)
                                    }
                                }
                            }
                        }
                        Component {
                            id: numberField
                            SettingsSlider {
                                label: row.modelData.label
                                from: row.modelData.min !== undefined ? row.modelData.min : 0
                                to: row.modelData.max !== undefined ? row.modelData.max : 100
                                suffix: row.modelData.suffix || ""
                                value: Number(inspector.valueOf(row.modelData))
                                onMoved: function(v) {
                                    DesktopWidgetState.setSetting(inspector.instanceId, row.modelData.key, v)
                                }
                            }
                        }
                        Component {
                            id: textField
                            Item {
                                implicitHeight: 52
                                Text {
                                    id: tfLabel
                                    text: row.modelData.label
                                    color: Theme.fg
                                    font { family: Theme.fontUi; pixelSize: Theme.sizeBody }
                                }
                                Rectangle {
                                    anchors { top: tfLabel.bottom; topMargin: 2; left: parent.left; right: parent.right }
                                    height: 28
                                    radius: Theme.radiusS
                                    color: Qt.rgba(Theme.bg.r, Theme.bg.g, Theme.bg.b, 0.7)
                                    border.width: 1
                                    border.color: tfInput.activeFocus ? Theme.accentBorder : Theme.borderSubtle
                                    TextInput {
                                        id: tfInput
                                        anchors { fill: parent; leftMargin: 8; rightMargin: 8 }
                                        verticalAlignment: TextInput.AlignVCenter
                                        text: String(inspector.valueOf(row.modelData))
                                        color: Theme.fg
                                        clip: true
                                        selectByMouse: true
                                        font { family: Theme.fontUi; pixelSize: Theme.sizeSmall + 1 }
                                        onTextEdited: DesktopWidgetState.setSetting(
                                            inspector.instanceId, row.modelData.key, text)
                                    }
                                }
                            }
                        }
                    }
                }
            }

            Item { width: 1; height: Theme.unit }
        }
    }
}
