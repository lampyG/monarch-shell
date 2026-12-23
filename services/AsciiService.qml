pragma Singleton
import QtQuick
import Quickshell
import qs.core

// ASCII wallpaper mode. WallpaperLayer does the drawing.
Singleton {
    readonly property bool enabled: Settings.data.asciiWallpaper
}
