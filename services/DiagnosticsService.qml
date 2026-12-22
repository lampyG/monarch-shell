pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core
import "../core/Diagnostics.js" as Diag
import "../core/Contrast.js" as Contrast
import qs.theme

// Collects versions, monitors, shaders, optional tools, service status and
// Hyprland config errors on request. One probe process per run, no polling.
Singleton {
    id: root
    property var probe: Diag.parseProbe("")
    property bool running: probeProc.running
    property bool ran: false

    readonly property string qtVersion: typeof Qt.version !== "undefined" ? String(Qt.version) : ""

    readonly property var screenInfo: {
        var out = []
        for (var i = 0; i < Quickshell.screens.length; i++) {
            var s = Quickshell.screens[i]
            out.push({ name: s.name, width: s.width, height: s.height, scale: s.devicePixelRatio })
        }
        return out
    }

    readonly property var services: [
        { name: "hyprctl (layout, reload)", ok: !SystemService.hyprctlMissing, detail: SystemService.hyprctlMissing ? "not installed" : "" },
        { name: "Hyprland live settings", ok: !HyprlandService.missing && HyprlandService.writeSupported,
          detail: HyprlandService.missing ? "hyprctl missing" : !HyprlandService.writeSupported ? "writes rejected, read-only" : "mode " + HyprlandService.mode },
        { name: "NetworkManager (nmcli)", ok: !SystemService.nmcliMissing, detail: SystemService.nmcliMissing ? "nmcli not installed" : "" },
        { name: "Bluetooth adapter", ok: !!SystemService.btAdapter, detail: SystemService.btAdapter ? "" : "no adapter or bluetoothd not running" },
        { name: "Matugen colours", ok: Matugen.available, detail: Matugen.available ? "" : "using fallback accent" }
    ]

    // WCAG contrast of the live palette. 4.5 for text, 3 for UI/accents.
    readonly property var contrast: Contrast.audit([
        { name: "Text on panels", fg: Theme.fg, bg: Theme.surface },
        { name: "Text on frame", fg: Theme.fg, bg: Theme.bg },
        { name: "Muted text on panels", fg: Theme.muted, bg: Theme.surface },
        { name: "Accent on panels", fg: Theme.accent, bg: Theme.surface, min: 3 },
        { name: "Danger on panels", fg: Theme.danger, bg: Theme.surface, min: 3 }
    ])

    readonly property var missing: Diag.missingDeps(root.probe.deps)

    readonly property string report: Diag.formatReport({ probe: root.probe, qt: root.qtVersion, screens: root.screenInfo, services: root.services, contrast: root.contrast })

    function run() { if (!probeProc.running) probeProc.running = true }
    function copyReport() { Quickshell.execDetached(["sh", "-c", 'printf %s "$1" | wl-copy', "sh", root.report]) }

    Process {
        id: probeProc
        command: ["sh", "-c", Diag.probeScript(), "sh", Quickshell.shellPath("shaders")]
        stdout: StdioCollector { onStreamFinished: { root.probe = Diag.parseProbe(text); root.ran = true } }
    }
}
