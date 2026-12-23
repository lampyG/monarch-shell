import QtQuick
import Quickshell
import Quickshell.Io
import qs.core
import qs.services
import qs.theme

// Choose any image or video to show as ASCII on this widget's monitor.
Item {
    id: widget
    property bool editMode: false
    readonly property var host: QsWindow.window
    readonly property string monitor: host && host.screen ? host.screen.name : ""
    readonly property string current: monitor ? WallpaperService.currentFor(monitor) : ""

    Process {
        id: chooser
        command: ["zenity", "--file-selection", "--title=Choose media for ASCII wallpaper",
            "--file-filter=Images and videos | *.png *.jpg *.jpeg *.webp *.bmp *.gif *.mp4 *.mkv *.webm *.mov *.avi *.PNG *.JPG *.JPEG *.MP4"]
        stdout: StdioCollector { id: chosen }
        onExited: function(code) {
            var path = chosen.text.replace(/\n$/, "")
            if (code === 0 && path) {
                Settings.set("asciiWallpaper", true)
                WallpaperService.setWallpaper(widget.monitor, path)
            }
            else if (code !== 1) console.warn("monarch-shell: file chooser failed, is zenity installed?", code)
        }
    }

        Column {
            anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 6 }
            spacing: 10

            Text {
                width: parent.width
                text: widget.current ? widget.current.split("/").pop() : "No media chosen"
                elide: Text.ElideMiddle
                color: "white"
                font { family: Theme.fontUi; pixelSize: 13 }
            }

            Rectangle {
                width: parent.width
                height: 40
                radius: 12
                color: Theme.accent
                opacity: button.containsMouse ? 0.85 : 1

                Text {
                    anchors.centerIn: parent
                    text: chooser.running ? "Choosing…" : "Choose media"
                    color: "#101014"
                    font { family: Theme.fontUi; pixelSize: 14; bold: true }
                }

                MouseArea {
                    id: button
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (!chooser.running) chooser.running = true
                }
            }
        }
}
