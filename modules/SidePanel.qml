import QtQuick
import QtQuick.Effects
import Quickshell
import qs.theme
import qs.core
import qs.components
import qs.services

// Left surface: vertical wallpaper scroller for the shell's Wallpapers folder.
// Five rows are always drawn around the current index (no scrolling viewport,
// so nothing can drift when search or the colour filter changes the list).
// Moving one step offsets the rows by a whole step and animates that offset
// back to zero, which gives a smooth slide that wraps forever.
// Click applies a wallpaper to this monitor, wheel moves through the list.
Item {
    id: panel
    required property var screen
    property bool active: false
    anchors.fill: parent

    readonly property string monitor: panel.screen.name || ""
    readonly property int count: WallpaperService.files.length
    property int currentIndex: 0
    readonly property real rowSpacing: 8
    readonly property real rowStep: rowHeight + rowSpacing
    // Fractional slide in rows; 0 at rest, animates toward 0 after each step.
    property real slideOffset: 0

    // Rows drawn on each side of the centre. Rows beyond the visible ones exist
    // so their images are already loaded when they slide in.
    readonly property int span: 3
    readonly property int winLo: -Math.min(span, Math.floor((count - 1) / 2))
    readonly property int winHi: Math.min(span, Math.ceil((count - 1) / 2))
    // Files around the current index. The model is keyed by file, so a row (and
    // its already-loaded image) stays attached to its file as the window moves
    // instead of being re-pointed at a new one on every step.
    readonly property var windowPaths: {
        var out = []
        if (!panel.count) return out
        for (var o = panel.winLo; o <= panel.winHi; o++)
            out.push(WallpaperService.files[panel.mod(panel.currentIndex + o)])
        return out
    }

    // Touchpads send many small deltas; step once per full wheel notch (120).
    property real wheelAcc: 0
    function wheelStep(delta) {
        panel.wheelAcc += delta
        while (panel.wheelAcc <= -120) { panel.wheelAcc += 120; panel.select(1) }
        while (panel.wheelAcc >= 120) { panel.wheelAcc -= 120; panel.select(-1) }
    }
    readonly property real rowHeight: Math.max(60, Math.min(168, (stage.height - rowSpacing * 2) / 3))

    onActiveChanged: {
        if (active) {
            panel.resetList()
            searchInput.forceActiveFocus()
        }
    }

    function mod(i) { return ((i % panel.count) + panel.count) % panel.count }

    function resetList() {
        slideAnim.stop()
        panel.slideOffset = 0
        if (!panel.count) {
            panel.currentIndex = 0
            return
        }
        var cur = WallpaperService.currentFor(panel.monitor)
        var i = WallpaperService.files.indexOf(cur)
        panel.currentIndex = i >= 0 ? i : 0
        panel.ensureVideos()
    }

    function select(step) {
        if (!panel.count) return
        panel.currentIndex = panel.mod(panel.currentIndex + step)
        // Rows now show items `step` further on, so start them `step` rows
        // away from rest and glide back. Adding to the running value keeps
        // fast wheel scrolling continuous.
        panel.slideOffset = Math.max(-1.5, Math.min(1.5, panel.slideOffset + step))
        slideAnim.restart()
        panel.ensureVideos()
    }

    NumberAnimation {
        id: slideAnim
        target: panel
        property: "slideOffset"
        to: 0
        duration: Theme.reduceMotion ? 0 : Theme.durNormal
        easing.type: Easing.OutCubic
    }

    function ensureVideos() {
        if (!panel.count) return
        for (var d = -panel.span; d <= panel.span; d++) {
            var path = WallpaperService.files[panel.mod(panel.currentIndex + d)]
            if (panel.isVideo(path)) ThumbnailService.ensure(path)
        }
    }

    function isVideo(path) { return /\.(mp4|mkv|webm|mov|avi|gif)$/i.test(path) }

    // Build a valid file:// URL: percent-encode each path component
    // (spaces, [], (), non-ASCII, #, ?, %, ...) while preserving slashes.
    function fileUrl(path) {
        if (!path) return ""
        var pieces = String(path).split("/")
        for (var i = 0; i < pieces.length; i++)
            pieces[i] = encodeURIComponent(pieces[i])
        return "file://" + pieces.join("/")
    }

    Item {
        id: stage
        clip: true
        anchors {
            left: parent.left
            right: parent.right
            top: parent.top
            bottom: controls.top
            bottomMargin: Theme.unit
        }

        MouseArea {
            anchors.fill: parent
            onWheel: function(wheel) {
                panel.wheelStep(wheel.angleDelta.y)
                wheel.accepted = true
            }
        }

        Repeater {
            model: ScriptModel { values: panel.windowPaths }
            delegate: Item {
                id: row
                required property string modelData
                required property int index
                readonly property string path: modelData
                readonly property bool current: row.path === WallpaperService.currentFor(panel.monitor)
                readonly property int offset: index + panel.winLo
                // Distance from the centre in rows, fractional while sliding.
                readonly property real dist: offset + panel.slideOffset
                readonly property real away: Math.min(Math.abs(dist), 2)

                width: stage.width
                height: panel.rowHeight
                y: (stage.height - height) / 2 + dist * panel.rowStep
                visible: Math.abs(dist) < 2.5
                scale: Math.max(0.55, 1 - away * 0.16)
                opacity: Math.max(0.35, 1 - away * 0.34)
                z: -away

                Rectangle {
                    anchors.fill: parent
                    radius: Theme.radiusM
                    // No fill: a square-cornered backing rect would peek out
                    // past the rounded image at the corners.
                    color: "transparent"
                    border.width: 0
                    clip: true

                    Image {
                        id: thumb
                        anchors.fill: parent
                        // Rendered through the masked effect below; hide the
                        // raw square-cornered copy.
                        opacity: 0
                        // Fill the whole card instead of letterboxing a 16:9
                        // image into a wider row with dark side bars.
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        cache: true
                        mipmap: true
                        // Decode at thumbnail size, not full resolution, so a
                        // 4K wallpaper doesn't take a moment to load each time.
                        sourceSize: Qt.size(960, 540)
                        source: panel.isVideo(row.path)
                            ? (ThumbnailService.done.indexOf(row.path) >= 0
                                ? panel.fileUrl(ThumbnailService.fileFor(row.path)) : "")
                            : panel.fileUrl(row.path)
                    }

                    // Rectangle.clip ignores its radius, so mask the image to
                    // the same rounded shape as the outline.
                    Rectangle {
                        id: thumbMask
                        width: thumb.width
                        height: thumb.height
                        radius: Theme.radiusM
                        color: "white"
                        visible: false
                    }
                    MultiEffect {
                        anchors.fill: parent
                        source: thumb
                        maskEnabled: true
                        maskSource: thumbMask
                    }

                    // Draw the outline above the image — a Rectangle's own
                    // border sits under its children and would be hidden.
                    Rectangle {
                        anchors.fill: parent
                        radius: parent.radius
                        color: "transparent"
                        border.width: row.current ? 2 : 1
                        border.color: row.current ? Theme.accent : Theme.borderSubtle
                        z: 2
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        // Glide the clicked row to the centre, then apply it.
                        if (row.offset !== 0) panel.select(row.offset)
                        WallpaperService.setWallpaper(panel.monitor, row.path)
                    }
                    onWheel: function(wheel) {
                        panel.wheelStep(wheel.angleDelta.y)
                        wheel.accepted = true
                    }
                }
            }
        }
    }

    Text {
        anchors {
            horizontalCenter: parent.horizontalCenter
            top: parent.top
            topMargin: Theme.unit * 4
        }
        width: parent.width - Theme.unit * 6
        visible: panel.count === 0
        text: "No wallpapers found in\n" + WallpaperService.folder
        color: Theme.muted
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        font { family: Theme.fontUi; pixelSize: Theme.sizeSmall }
    }

    Column {
        id: controls
        anchors {
            left: parent.left
            right: parent.right
            bottom: parent.bottom
            margins: Theme.unit * 2
        }
        spacing: Theme.unit * 2

        Rectangle {
            visible: PopupConfig.blockOn("side", "search")
            width: parent.width
            height: 40
            radius: Theme.radiusS
            color: Qt.rgba(Theme.bg.r, Theme.bg.g, Theme.bg.b, 0.7)
            border.width: 1
            border.color: Theme.borderSubtle

            Text {
                anchors { left: parent.left; leftMargin: 10; verticalCenter: parent.verticalCenter }
                text: "\uf002"
                color: Theme.muted
                font { family: Theme.fontIcon; pixelSize: 15 }
            }
            TextInput {
                id: searchInput
                anchors {
                    left: parent.left
                    leftMargin: 32
                    right: parent.right
                    rightMargin: 10
                    verticalCenter: parent.verticalCenter
                }
                color: Theme.fg
                font { family: Theme.fontUi; pixelSize: Theme.sizeBody }
                onTextChanged: WallpaperService.setSearch(text)
                Keys.onEscapePressed: {
                    if (text) text = ""
                    else ShellState.hide("side")
                }
            }
            Text {
                anchors { left: searchInput.left; verticalCenter: parent.verticalCenter }
                text: "Search wallpapers"
                visible: searchInput.text === ""
                color: Theme.muted
                font { family: Theme.fontUi; pixelSize: Theme.sizeBody }
            }
        }

        Row {
            visible: PopupConfig.blockOn("side", "colors")
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 10

            Repeater {
                model: WallpaperService.colors
                delegate: Item {
                    id: swatch
                    width: 26
                    height: 26
                    required property var modelData
                    readonly property bool isAll: modelData.name === ""
                    readonly property bool selected: WallpaperService.colorFilter === modelData.name

                    // Idle swatches are circles; the selected one morphs into a flower.
                    MaterialShape {
                        anchors.fill: parent
                        shape: swatch.selected ? "flower" : "circle"
                        color: swatch.isAll ? "transparent" : modelData.color
                        borderWidth: swatch.isAll ? (swatch.selected ? 2 : 1) : (swatch.selected ? 2 : 0)
                        borderColor: swatch.isAll
                            ? (swatch.selected ? Theme.accent : Theme.muted) : Theme.fg
                        opacity: swatch.selected || swatch.isAll ? 1 : 0.8
                        Behavior on opacity { NumberAnimation { duration: Theme.reduceMotion ? 0 : 140 } }
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: WallpaperService.setColor(modelData.name)
                    }
                }
            }
        }
    }

    Connections {
        target: WallpaperService
        function onFilesChanged() { panel.resetList() }
    }
    Component.onCompleted: panel.resetList()
}
