import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.services
import qs.theme

// Background layer that shows this monitor's wallpaper as ASCII art.
PanelWindow {
    id: layer
    required property var screenInfo

    screen: screenInfo
    visible: AsciiService.enabled
    color: "black"
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    mask: Region {}
    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.namespace: "monarch-ascii"

    readonly property string source: WallpaperService.currentFor(screenInfo.name)
    readonly property string size: Math.round(screenInfo.width * screenInfo.devicePixelRatio)
        + "x" + Math.round(screenInfo.height * screenInfo.devicePixelRatio)
    readonly property var job: AsciiService.enabled && source !== ""
        ? ["python3", Quickshell.shellPath("tools/ascii_wallpaper.py"), source, "--size", size]
        : []
    property string running: ""
    property string output: ""

    function render() {
        // A newer pick cancels the old render; onExited starts the new one.
        if (renderer.running) {
            if (JSON.stringify(job) !== running) renderer.running = false
            return
        }
        if (!job.length) return
        running = JSON.stringify(job)
        renderer.command = job
        renderer.running = true
    }
    onJobChanged: Qt.callLater(render)
    Component.onCompleted: Qt.callLater(render)

    // wp-picker was used directly: follow it and stop the daemon it started.
    readonly property string saved: WallpaperService.savedFor(screenInfo.name)
    property string lastSaved: ""
    onSavedChanged: {
        if (AsciiService.enabled && lastSaved !== "" && saved !== "") {
            AsciiService.pick(screenInfo.name, saved)
            AsciiService.takeOver()
        }
        lastSaved = saved
    }

    Process {
        id: renderer
        // Each printed line is a file that is ready to show.
        stdout: SplitParser {
            onRead: function(line) {
                if (JSON.stringify(layer.job) === layer.running) layer.output = line.trim()
            }
        }
        stderr: StdioCollector { id: errors }
        onExited: function(code) {
            Qt.callLater(function() {
                if (JSON.stringify(layer.job) !== layer.running) layer.render()
                else if (code !== 0) console.warn("monarch-shell: ascii render failed:", errors.text)
            })
        }
    }

    Image {
        anchors.fill: parent
        visible: !layer.output.endsWith(".mp4")
        source: AsciiService.enabled && layer.output && !layer.output.endsWith(".mp4")
            ? "file://" + layer.output : ""
        asynchronous: true
    }

    // Build a fresh player for every video: swapping the source can stall it.
    // Loaded by URL so a missing QtMultimedia only affects video wallpapers.
    function reloadVideo() {
        video.active = false
        Qt.callLater(function() {
            video.active = AsciiService.enabled && layer.output.endsWith(".mp4")
        })
    }
    onOutputChanged: reloadVideo()
    onVisibleChanged: reloadVideo()

    Loader {
        id: video
        anchors.fill: parent
        active: false
        source: "AsciiVideo.qml"
        onLoaded: item.path = layer.output
    }

    // Shown while converting. The delay stops cached files flashing it.
    Timer {
        id: busyDelay
        interval: 600
        running: renderer.running
    }

    Rectangle {
        id: busyLabel
        visible: renderer.running && !busyDelay.running
        anchors { top: parent.top; horizontalCenter: parent.horizontalCenter; topMargin: 72 }
        width: busyText.implicitWidth + 32
        height: busyText.implicitHeight + 16
        radius: height / 2
        color: "#d9000000"
        border { width: 1; color: Theme.accent }

        Text {
            id: busyText
            anchors.centerIn: parent
            text: "Converting wallpaper to ASCII…"
            color: "white"
            font { family: Theme.fontUi; pixelSize: 14 }
        }
    }
}
