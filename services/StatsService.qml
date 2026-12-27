pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// CPU, memory and temperature history for the dashboard. It only samples
// while the dashboard is open, so it costs nothing the rest of the time.
// Values are fractions (0..1); the lists hold the newest `capacity` samples.
Singleton {
    id: root

    property int users: 0    // desktop widgets showing stats
    readonly property bool active: ShellState.dashboardOpen || users > 0
    property real gpuNow: 0
    property bool hasGpu: false
    readonly property int capacity: 48

    property var cpu: []
    property var mem: []
    property var temp: []
    property real cpuNow: 0
    property real memNow: 0
    property real tempC: 0
    property bool hasTemp: false

    property string hostname: ""
    property real uptimeSeconds: 0
    readonly property string uptimeText: {
        var s = Math.floor(uptimeSeconds)
        var d = Math.floor(s / 86400)
        var h = Math.floor((s % 86400) / 3600)
        var m = Math.floor((s % 3600) / 60)
        if (s <= 0) return ""
        if (d > 0) return "up " + d + "d " + h + "h"
        if (h > 0) return "up " + h + "h " + m + "m"
        return "up " + m + "m"
    }

    // Previous /proc/stat totals, to turn counters into a percentage.
    property real lastTotal: 0
    property real lastIdle: 0

    function pushed(list, value) {
        var next = list.slice()
        next.push(value)
        if (next.length > root.capacity) next.shift()
        return next
    }

    function readStat(text) {
        var first = (text || "").split("\n")[0].trim().split(/\s+/)
        if (first.length < 5 || first[0] !== "cpu") return
        var total = 0
        for (var i = 1; i < Math.min(first.length, 9); i++) total += Number(first[i]) || 0
        var idle = (Number(first[4]) || 0) + (Number(first[5]) || 0)
        if (root.lastTotal > 0 && total > root.lastTotal) {
            var busy = 1 - (idle - root.lastIdle) / (total - root.lastTotal)
            root.cpuNow = Math.max(0, Math.min(1, busy))
            root.cpu = root.pushed(root.cpu, root.cpuNow)
        }
        root.lastTotal = total
        root.lastIdle = idle
    }

    function readMem(text) {
        var total = /MemTotal:\s+(\d+)/.exec(text || "")
        var avail = /MemAvailable:\s+(\d+)/.exec(text || "")
        if (!total || !avail || Number(total[1]) <= 0) return
        root.memNow = Math.max(0, Math.min(1, 1 - Number(avail[1]) / Number(total[1])))
        root.mem = root.pushed(root.mem, root.memNow)
    }

    function readTemp(text) {
        var milli = Number((text || "").trim())
        if (!isFinite(milli) || milli <= 0) { root.hasTemp = false; return }
        root.tempC = milli / 1000
        root.hasTemp = true
        root.temp = root.pushed(root.temp, Math.max(0, Math.min(1, root.tempC / 100)))
    }

    function sample() {
        statFile.reload()
        memFile.reload()
        tempFile.reload()
        uptimeFile.reload()
        if (!gpuProc.running) gpuProc.running = true
    }

    // NVIDIA through nvidia-smi, otherwise the amdgpu sysfs counter.
    Process {
        id: gpuProc
        command: ["sh", "-c", "v=$(nvidia-smi --query-gpu=utilization.gpu --format=csv,noheader,nounits 2>/dev/null | head -n1); case $v in ''|*[!0-9]*) v=$(cat /sys/class/drm/card*/device/gpu_busy_percent 2>/dev/null | head -n1);; esac; echo $v"]
        stdout: StdioCollector {
            onStreamFinished: {
                var n = parseInt(text)
                root.hasGpu = !isNaN(n)
                if (root.hasGpu) root.gpuNow = Math.max(0, Math.min(1, n / 100))
            }
        }
    }

    FileView { id: statFile; path: "/proc/stat"; printErrors: false; onLoaded: root.readStat(text()) }
    FileView { id: memFile; path: "/proc/meminfo"; printErrors: false; onLoaded: root.readMem(text()) }
    FileView {
        id: tempFile
        path: "/sys/class/thermal/thermal_zone0/temp"
        printErrors: false
        onLoaded: root.readTemp(text())
        onLoadFailed: root.hasTemp = false
    }
    FileView {
        id: uptimeFile
        path: "/proc/uptime"
        printErrors: false
        onLoaded: root.uptimeSeconds = Number(text().split(" ")[0]) || 0
    }
    FileView {
        id: hostFile
        path: "/proc/sys/kernel/hostname"
        printErrors: false
        onLoaded: root.hostname = text().trim()
    }

    Timer {
        interval: 1500
        repeat: true
        running: root.active
        triggeredOnStart: true
        onTriggered: root.sample()
    }
}
