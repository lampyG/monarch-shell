import QtQuick
import Quickshell
import qs.theme
import qs.core
import qs.components
import qs.services
import qs.animations

// Centre-bottom launcher. Typing ">" enters command mode:
// >wallpaper  >settings  >media  >reload  >lock.
// Anything else searches installed desktop entries.
Item {
    id: launcher
    property bool active: false
    property bool reveal: false
    anchors.fill: parent

    signal closeRequested()
    signal lockRequested()

    ListModel { id: commands }

    Component.onCompleted: {
        commands.append({ title: "wallpaper", subtitle: "Open the wallpaper chooser", id: "wallpaper", glyph: "\uf03e" })
        commands.append({ title: "settings", subtitle: "Shell preferences", id: "settings", glyph: "\uf013" })
        commands.append({ title: "media", subtitle: "Playback controls", id: "media", glyph: "\uf04b" })
        commands.append({ title: "reload", subtitle: "Reload this shell", id: "reload", glyph: "\uf021" })
        commands.append({ title: "lock", subtitle: "Lock the session", id: "lock", glyph: "\uf023" })
    }

    property bool commandMode: input.text.indexOf(">") === 0
    property var results: []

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
                    out.push({
                        title: c.title, subtitle: c.subtitle, kind: "command", id: c.id, entry: null,
                        iconSource: "", glyph: c.glyph || "\uf013"
                    })
            }
        } else {
            var apps = DesktopEntries.applications.values
            var matches = []
            for (var j = 0; j < apps.length; j++) {
                var app = apps[j]
                var appName = app.name || ""
                var lowerName = appName.toLowerCase()
                var hay = lowerName + " " + (app.comment || "").toLowerCase()
                if (query && hay.indexOf(query) < 0) continue
                // Rank: name prefix, then name substring, then description match.
                var rank = !query || lowerName.indexOf(query) === 0 ? 0
                    : lowerName.indexOf(query) > 0 ? 1 : 2
                matches.push({ rank: rank, name: lowerName, app: app })
            }
            matches.sort(function(a, b) {
                return a.rank !== b.rank ? a.rank - b.rank : a.name.localeCompare(b.name)
            })
            for (var m = 0; m < matches.length && out.length < 40; m++) {
                var entry = matches[m].app
                out.push({
                    title: entry.name || "", subtitle: entry.comment || "", kind: "app", id: "", entry: entry,
                    iconSource: entry.icon ? Quickshell.iconPath(entry.icon, true) : "",
                    glyph: "\uf013"
                })
            }
        }
        launcher.results = out
        list.currentIndex = out.length ? 0 : -1
    }

    function run(index) {
        if (index < 0 || index >= launcher.results.length) return
        var r = launcher.results[index]
        launcher.closeRequested()       // clears requested + hover-open state

        if (r.kind === "app") {
            r.entry.execute()
        } else if (r.id === "wallpaper") {
            ShellState.show("side")
        } else if (r.id === "settings") {
            ShellState.show("settings")
        } else if (r.id === "media") {
            ShellState.show("quick")
        } else if (r.id === "reload") {
            Quickshell.reload(false)
        } else if (r.id === "lock") {
            launcher.lockRequested()
        }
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

    Column {
        anchors.fill: parent
        anchors.margins: Theme.unit * 3
        spacing: Theme.unit * 2

        Item {
            id: searchBar
            property real riseY: 0
            transform: Translate { y: searchBar.riseY }
            width: parent.width
            height: 42
            MaterialShape {
                anchors.fill: parent
                stretch: true
                shape: "rounded"
                color: Qt.rgba(Theme.bg.r, Theme.bg.g, Theme.bg.b, 0.6)
                borderWidth: 1
                borderColor: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.25)
            }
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
                Keys.onEscapePressed: launcher.closeRequested()
                Keys.onUpPressed: {
                    if (list.currentIndex > 0) list.currentIndex--
                }
                Keys.onDownPressed: {
                    if (list.currentIndex < launcher.results.length - 1) list.currentIndex++
                }
                Keys.onReturnPressed: launcher.run(list.currentIndex)
                Keys.onEnterPressed: launcher.run(list.currentIndex)
            }
        }

        ListView {
            id: list
            property real riseY: 0
            transform: Translate { y: list.riseY }
            width: parent.width
            height: parent.height - 50
            clip: true
            model: launcher.results
            delegate: Item {
                width: list.width
                height: 44
                required property var modelData
                required property int index

                MaterialShape {
                    anchors.fill: parent
                    stretch: true
                    shape: "rounded"
                    color: index === list.currentIndex
                        ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.2)
                        : "transparent"
                }
                // Tonal tile behind the icon; scalloped on the selected row.
                MaterialShape {
                    anchors { left: parent.left; leftMargin: 4; verticalCenter: parent.verticalCenter }
                    width: 32
                    height: 32
                    shape: index === list.currentIndex ? "cookie9" : "circle"
                    color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b,
                                   index === list.currentIndex ? 0.22 : 0.10)
                }
                Item {
                    id: iconBox
                    anchors { left: parent.left; leftMargin: 8; verticalCenter: parent.verticalCenter }
                    width: 24
                    height: 24
                    property bool iconFailed: false

                    Image {
                        anchors.fill: parent
                        source: modelData && modelData.iconSource ? modelData.iconSource : ""
                        asynchronous: true
                        mipmap: true
                        fillMode: Image.PreserveAspectFit
                        visible: modelData && modelData.iconSource ? !iconBox.iconFailed : false
                        onStatusChanged: {
                            if (status === Image.Error) iconBox.iconFailed = true
                            else if (status === Image.Ready) iconBox.iconFailed = false
                        }
                    }
                    Text {
                        anchors.centerIn: parent
                        text: modelData && modelData.glyph ? modelData.glyph : "\uf013"
                        visible: !(modelData && modelData.iconSource) || iconBox.iconFailed
                        color: index === list.currentIndex ? Theme.accent : Theme.muted
                        font { family: Theme.fontIcon; pixelSize: 17 }
                    }
                }
                Text {
                    anchors { left: parent.left; leftMargin: 42; verticalCenter: parent.verticalCenter }
                    text: (modelData && modelData.kind === "command" ? "> " : "") + (modelData && modelData.title ? modelData.title : "")
                    color: index === list.currentIndex ? Theme.accent : Theme.fg
                    font { family: Theme.fontUi; pixelSize: Theme.sizeBody }
                }
                Text {
                    anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                    text: modelData && modelData.subtitle ? modelData.subtitle : ""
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

    StaggeredReveal {
        trigger: launcher.reveal
        targets: [searchBar, list]
    }
}
