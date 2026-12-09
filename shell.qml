import QtQuick
import Quickshell
import qs.core
import qs.surfaces
import qs.theme
import qs.modules

// One coherent shell per monitor: a wraparound frame with four surfaces that
// melt out of it. This file only wires modules together.
Scope {
    id: shell

    Variants {
        model: Quickshell.screens

        Scope {
            required property var modelData

            SurfaceField {
                id: surfaceField
                screen: modelData

                surfaces: [
                    Surface {
                        edge: "top"
                        feel: "fast"
                        bodyWidth: Math.min(1200, parent.width - Theme.screenMargin * 2)
                        bodyHeight: Theme.barHeight
                        centerRatio: 0.5
                        gap: Theme.frameThickness   // docked against the frame
                        hoverWidth: 420
                        contentFadeStart: 0.3
                        showCloseButton: false
                        glassBackdrop: surfaceField.screenCapture
                        requestedOpen: ShellState.topOpen
                        onActivated: ShellState.toggle("top")
                        onCloseRequested: ShellState.hide("top")

                        TopBar { screen: modelData; barWindow: surfaceField }
                    },
                    Surface {
                        id: sideSurface
                        edge: "left"
                        feel: "jelly"
                        bodyWidth: 400
                        bodyHeight: Math.min(640, parent.height - 120)
                        centerRatio: 0.5
                        glassBackdrop: surfaceField.screenCapture
                        requestedOpen: ShellState.sideOpen
                        onActivated: ShellState.toggle("side")
                        onCloseRequested: ShellState.hide("side")

                        SidePanel { screen: modelData; active: sideSurface.open }
                    },
                    Surface {
                        edge: "bottom"
                        feel: "jelly"
                        bodyWidth: 440
                        bodyHeight: 360
                        centerRatio: 0.75
                        glassBackdrop: surfaceField.screenCapture
                        requestedOpen: ShellState.quickOpen
                        onActivated: ShellState.toggle("quick")
                        onCloseRequested: ShellState.hide("quick")

                        QuickPanel {}
                    },
                    Surface {
                        id: launcherSurface
                        edge: "bottom"
                        feel: "fast"
                        bodyWidth: 600
                        bodyHeight: 440
                        centerRatio: 0.5
                        contentFadeStart: 0.3
                        glassBackdrop: surfaceField.screenCapture
                        requestedOpen: ShellState.launcherOpen
                        onActivated: ShellState.toggle("launcher")
                        onCloseRequested: ShellState.hide("launcher")

                        Launcher {
                            active: launcherSurface.open
                            onCloseRequested: launcherSurface.requestClose()
                        }
                    }
                ]
            }

            FrameReserve { screenInfo: modelData }
            DesktopWidgetLayer { screenInfo: modelData }
        }
    }
}
