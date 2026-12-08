import QtQuick
import Quickshell
import qs.theme
import qs.core
import qs.services

// Centre-bottom launcher. Typing ">" enters command mode:
// >wallpaper  >settings  >media  >reload  >lock.
// Anything else searches installed desktop entries.
Item {
    id: launcher
    property bool active: false
    anchors.fill: parent

    ListModel { id: commands }

    Component.onCompleted: {
        commands.append({ title: "wallpaper", subtitle: "Open the wallpaper chooser", id: "wallpaper" })
        commands.append({ title: "settings", subtitle: "Frame and quick settings", id: "settings" })
        commands.append({ title: "media", subtitle: "Playback controls", id: "media" })
        commands.append({ title: "reload", subtitle: "Reload this shell", id: "reload" })
        commands.append({ title: "lock", subtitle: "Lock the session", id: "lock" })
    }

    property bool commandMode: input.text.indexOf(">") === 0
    property var results: []

    onCommandModeChanged: launcher.rebuild()

    function rebuild() {
        var rawQuery = input.text || ""
        var query = rawQuery.trim().toLowerCase()
        var mode = rawQuery.indexOf(">") === 0
        var out = []

        if (mode) {
            var q = query.slice(1).trim()
            for (var i = 0; i < commands.count; i++) {
                var c = commands.get(i)
                if (!q || c.title.indexOf(q) >= 0)
                    out.push({ title: c.title, subtitle: c.subtitle, kind: "command", id: c.id, entry: null })
            }
        } else {
            var apps = DesktopEntries.applications.values
            for (var j = 0; j < apps.length && out.length < 40; j++) {
                var app = apps[j]
                var hay = (app.name + " " + (app.comment || "")).toLowerCase()
                if (!query || hay.indexOf(query) >= 0)
                    out.push({ title: app.name, subtitle: app.comment || "", kind: "app", id: "", entry: app })
            }
        }
        launcher.results = out
        list.currentIndex = out.length ? 0 : -1
    }

    function run(index) {
        if (index < 0 || index >= launcher.results.length) return
        var r = launcher.results[index]
        if (r.kind === "app") {
            r.entry.execute()
        } else if (r.id === "wallpaper") {
            ShellState.show("side")
        } else if (r.id === "settings" || r.id === "media") {
            ShellState.show("quick")
        } else if (r.id === "reload") {
            Quickshell.reload()
        } else if (r.id === "lock") {
            SystemService.exec(["hyprlock"])
        }
        ShellState.hide("launcher")
    }

    onActiveChanged: {
        if (active) {
            input.text = ""
            launcher.rebuild()
            input.forceActiveFocus()
        }
    }

    Connections {
        target: DesktopEntries.applications
        function onValuesChanged() { if (launcher.active) launcher.rebuild() }
    }

    Keys.onEscapePressed: ShellState.hide("launcher")
    Keys.onUpPressed: {
        if (list.currentIndex > 0) list.currentIndex--
    }
    Keys.onDownPressed: {
        if (list.currentIndex < launcher.results.length - 1) list.currentIndex++
    }
    Keys.onReturnPressed: launcher.run(list.currentIndex)

    Column {
        anchors.fill: parent
        anchors.margins: Theme.unit * 3
        spacing: Theme.unit * 2

        Rectangle {
            width: parent.width
            height: 42
            radius: Theme.radiusM
            color: Qt.rgba(Theme.bg.r, Theme.bg.g, Theme.bg.b, 0.6)
            border.width: 1
            border.color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.25)
            Text {
                anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
                text: "\uf002"
                color: Theme.muted
                font { family: Theme.fontIcon; pixelSize: 18 }
            }
            Text {
                anchors { left: parent.left; leftMargin: 38; verticalCenter: parent.verticalCenter }
                text: "Search apps, or type > for commands"
                visible: input.text.length === 0
                color: Theme.muted
                font { family: Theme.fontUi; pixelSize: 16 }
            }
            TextInput {
                id: input
                anchors { left: parent.left; leftMargin: 38; right: parent.right; rightMargin: 12
                          verticalCenter: parent.verticalCenter }
                color: Theme.fg
                font { family: launcher.commandMode ? Theme.fontMono : Theme.fontUi; pixelSize: 16 }
                onTextChanged: launcher.rebuild()
                Keys.onEscapePressed: ShellState.hide("launcher")
                Keys.onUpPressed: {
                    if (list.currentIndex > 0) list.currentIndex--
                }
                Keys.onDownPressed: {
                    if (list.currentIndex < launcher.results.length - 1) list.currentIndex++
                }
                Keys.onReturnPressed: launcher.run(list.currentIndex)
            }
        }

        ListView {
            id: list
            width: parent.width
            height: parent.height - 50
            clip: true
            model: ScriptModel { values: launcher.results }
            delegate: Item {
                width: list.width
                height: 44
                required property string title
                required property string subtitle
                required property string kind
                required property string id
                required property var entry
                required property int index

                Rectangle {
                    anchors.fill: parent
                    radius: Theme.radiusS
                    color: index === list.currentIndex
                        ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.2)
                        : "transparent"
                }
                Text {
                    anchors { left: parent.left; leftMargin: 10; verticalCenter: parent.verticalCenter }
                    text: kind === "command" ? "> " + title : title
                    color: index === list.currentIndex ? Theme.accent : Theme.fg
                    font { family: Theme.fontUi; pixelSize: Theme.sizeBody }
                }
                Text {
                    anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                    text: subtitle || ""
                    elide: Text.ElideRight
                    color: Theme.muted
                    font { family: Theme.fontUi; pixelSize: Theme.sizeSmall }
                    width: parent.width * 0.45
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: launcher.run(index)
                }
            }
        }
    }
}
