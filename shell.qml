import QtQuick
import Quickshell
import qs.core
import qs.surfaces
import qs.theme

// Phase 1 skeleton: one surface field + four hover/morph bodies per monitor.
// Real widgets replace the labels in phase 2.
Scope {
    id: shell

    Variants {
        model: Quickshell.screens

        Scope {
            required property var modelData

            SurfaceField {
                screen: modelData

                surfaces: [
                    Surface {
                        edge: "top"
                        feel: "snappy"
                        bodyWidth: 700
                        bodyHeight: Theme.barHeight
                        centerRatio: 0.5
                        requestedOpen: ShellState.topOpen
                        onActivated: ShellState.toggle("top")

                        Row {
                            anchors.centerIn: parent
                            spacing: Theme.unit * 3
                            Text {
                                text: "一 二 三 四 五 六    ·    TOP PANEL"
                                color: Theme.fg
                                font { family: Theme.fontUi; pixelSize: Theme.sizeBody }
                            }
                            Text {
                                text: "×"
                                color: Theme.muted
                                font { family: Theme.fontUi; pixelSize: Theme.sizeHeading }
                                MouseArea { anchors.fill: parent; onClicked: ShellState.hide("top") }
                            }
                        }
                    },
                    Surface {
                        edge: "right"
                        feel: "jelly"
                        bodyWidth: 340
                        bodyHeight: 520
                        centerRatio: 0.5
                        requestedOpen: ShellState.sideOpen
                        onActivated: ShellState.toggle("side")

                        Column {
                            anchors.centerIn: parent
                            spacing: Theme.unit * 2
                            Text {
                                text: "WALLPAPER"
                                color: Theme.accent
                                font { family: Theme.fontUi; pixelSize: Theme.sizeHeading }
                            }
                            Text {
                                text: "wp-picker chooser (phase 2)"
                                color: Theme.muted
                                font { family: Theme.fontUi; pixelSize: Theme.sizeBody }
                            }
                        }
                    },
                    Surface {
                        edge: "bottom"
                        feel: "jelly"
                        bodyWidth: 420
                        bodyHeight: 300
                        centerRatio: 0.75
                        requestedOpen: ShellState.quickOpen
                        onActivated: ShellState.toggle("quick")

                        Column {
                            anchors.centerIn: parent
                            spacing: Theme.unit * 2
                            Text {
                                text: "QUICK SETTINGS"
                                color: Theme.accent
                                font { family: Theme.fontUi; pixelSize: Theme.sizeHeading }
                            }
                            Text {
                                text: "75% of screen width"
                                color: Theme.muted
                                font { family: Theme.fontUi; pixelSize: Theme.sizeBody }
                            }
                        }
                    },
                    Surface {
                        edge: "bottom"
                        feel: "soft"
                        bodyWidth: 560
                        bodyHeight: 400
                        centerRatio: 0.5
                        requestedOpen: ShellState.launcherOpen
                        onActivated: ShellState.toggle("launcher")

                        Column {
                            anchors.centerIn: parent
                            spacing: Theme.unit * 2
                            Text {
                                text: "> LAUNCHER"
                                color: Theme.accent
                                font { family: Theme.fontMono; pixelSize: Theme.sizeHeading }
                            }
                            Text {
                                text: ">wallpaper  >settings  >media"
                                color: Theme.muted
                                font { family: Theme.fontMono; pixelSize: Theme.sizeBody }
                            }
                        }
                    }
                ]
            }

            FrameReserve { screenInfo: modelData }
        }
    }
}
