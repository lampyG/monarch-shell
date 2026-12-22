import QtQuick
import Quickshell
import qs.core
import qs.theme
import qs.components

// Browse, search and add widgets. Cards show the widget's glyph in a tile with
// its real default aspect ratio plus size and option count; they are static
// previews (live widgets may start services such as cava).
StudioPanel {
    id: library
    title: "Widget library"
    closable: true

    signal addRequested(string widgetId)

    property string category: ""      // "" means all

    function matches(def, q) {
        if (library.category !== "" && (def.category || "Other") !== library.category) return false
        if (q === "") return true
        return def.name.toLowerCase().indexOf(q) >= 0
            || def.description.toLowerCase().indexOf(q) >= 0
            || (def.category || "").toLowerCase().indexOf(q) >= 0
    }

    function filtered() {
        var q = searchField.text.trim().toLowerCase()
        var out = []
        var defs = WidgetRegistry.definitions
        for (var i = 0; i < defs.length; i++)
            if (matches(defs[i], q)) out.push(defs[i])
        return out
    }

    function categoryOptions() {
        var out = [{ key: "", label: "All" }]
        var cats = WidgetRegistry.categories()
        for (var i = 0; i < cats.length; i++) out.push({ key: cats[i], label: cats[i] })
        return out
    }

    Connections {
        target: DesktopWidgetState
        function onEditModeChanged() {
            if (!DesktopWidgetState.editMode) {
                searchField.text = ""
                library.category = ""
            }
        }
    }

    Column {
        anchors.fill: parent
        spacing: Theme.unit * 2

        Rectangle {
            width: parent.width
            height: 34
            radius: Theme.radiusS
            color: Qt.rgba(Theme.bg.r, Theme.bg.g, Theme.bg.b, 0.7)
            border.width: 1
            border.color: searchField.activeFocus ? Theme.accentBorder : Theme.borderSubtle
            TextInput {
                id: searchField
                anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                verticalAlignment: TextInput.AlignVCenter
                color: Theme.fg
                clip: true
                font { family: Theme.fontUi; pixelSize: Theme.sizeSmall }
            }
            Text {
                anchors { left: parent.left; leftMargin: 10; verticalCenter: parent.verticalCenter }
                text: "Search widgets"
                color: Theme.muted
                visible: searchField.text === ""
                font { family: Theme.fontUi; pixelSize: Theme.sizeSmall }
                MouseArea { anchors.fill: parent; onClicked: searchField.forceActiveFocus() }
            }
        }

        SettingsChoice {
            width: parent.width
            options: library.categoryOptions()
            current: library.category
            onPicked: function(key) { library.category = key }
        }

        ListView {
            id: list
            width: parent.width
            height: Math.max(0, parent.height - list.y)
            clip: true
            spacing: 2
            model: ScriptModel { values: library.filtered() }

            Text {
                anchors.centerIn: parent
                visible: list.count === 0
                text: "No widgets match"
                color: Theme.muted
                font { family: Theme.fontUi; pixelSize: Theme.sizeSmall }
            }

            delegate: Item {
                id: card
                required property var modelData
                width: list.width
                height: 76

                Rectangle {
                    anchors.fill: parent
                    radius: Theme.radiusS
                    color: hover.containsMouse ? Theme.hoverFill : "transparent"
                }

                // Preview tile: same aspect ratio as the widget's default size.
                Item {
                    id: tile
                    anchors { left: parent.left; leftMargin: 6; verticalCenter: parent.verticalCenter }
                    width: 76
                    height: 52
                    readonly property real aspect: card.modelData.height > 0
                        ? card.modelData.width / card.modelData.height : 2
                    Rectangle {
                        anchors.centerIn: parent
                        width: tile.aspect >= 76 / 52 ? 72 : 48 * tile.aspect
                        height: tile.aspect >= 76 / 52 ? 72 / tile.aspect : 48
                        radius: Theme.radiusS
                        color: Theme.accentFill
                        border.width: 1
                        border.color: Theme.accentBorder
                        Text {
                            anchors.centerIn: parent
                            text: card.modelData.glyph
                            color: Theme.accent
                            font { family: Theme.fontIcon; pixelSize: 18 }
                        }
                    }
                }

                Column {
                    anchors {
                        left: tile.right
                        leftMargin: 10
                        right: parent.right
                        rightMargin: 30
                        verticalCenter: parent.verticalCenter
                    }
                    spacing: 1
                    Text {
                        width: parent.width
                        text: card.modelData.name
                        elide: Text.ElideRight
                        color: Theme.fg
                        font { family: Theme.fontUi; pixelSize: Theme.sizeBody }
                    }
                    Text {
                        width: parent.width
                        text: card.modelData.description
                        elide: Text.ElideRight
                        maximumLineCount: 2
                        wrapMode: Text.WordWrap
                        color: Theme.muted
                        font { family: Theme.fontUi; pixelSize: Theme.sizeSmall }
                    }
                    Text {
                        width: parent.width
                        readonly property int options: card.modelData.settings ? card.modelData.settings.length : 0
                        text: (card.modelData.category || "Other") + " · " + card.modelData.width + "×" + card.modelData.height
                            + (options > 0 ? " · " + options + (options === 1 ? " option" : " options") : "")
                        elide: Text.ElideRight
                        color: Theme.muted
                        opacity: 0.8
                        font { family: Theme.fontUi; pixelSize: Theme.sizeSmall - 1 }
                    }
                }
                Text {
                    anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                    text: "\uf067"
                    color: Theme.accent
                    font { family: Theme.fontIcon; pixelSize: 15 }
                }

                MouseArea {
                    id: hover
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: library.addRequested(card.modelData.id)
                }
            }
        }
    }
}
