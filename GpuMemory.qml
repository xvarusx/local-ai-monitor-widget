import QtQuick
import Quickshell.Io

Item {
    id: root
    visible: false
    width: 0
    height: 0

    // real is 64-bit floating point; int overflows for GPU memory byte counts.
    property real usedVramBytes: 0
    property real totalVramBytes: 0
    property real freeVramBytes: 0
    property int temperatureC: -1
    property real timestamp: 0
    property bool running: false

    Process {
        id: nvidiaSmiProc
        command: ["nvidia-smi", "--query-gpu=memory.used,memory.total,temperature.gpu", "--format=csv,noheader,nounits", "-lms", "2000"]
        stdout: SplitParser {
            splitMarker: "\n"
            onRead: function(line) { if (root.running) root.parseLine(line) }
        }
        onRunningChanged: {
            if (!nvidiaSmiProc.running && root.running)
                Qt.callLater(function() { if (root.running) nvidiaSmiProc.running = true }, 5000)
        }
        onExited: function(code) {
            if (code !== 0 && root.running) {
                root.usedVramBytes = 0
                root.totalVramBytes = 0
                root.freeVramBytes = 0
                root.temperatureC = -1
                root.timestamp = 0
                console.warn("ai-card: nvidia-smi unavailable or exited with code", code)
            }
        }
    }

    function parseLine(line) {
        var parts = String(line).split(",")
        if (parts.length < 3) return
        var usedMb = Number(parts[0].trim())
        var totalMb = Number(parts[1].trim())
        var temp = Number(parts[2].trim())
        if (!isFinite(usedMb) || !isFinite(totalMb) || !isFinite(temp) || totalMb <= 0) return
        root.usedVramBytes = usedMb * 1048576
        root.totalVramBytes = totalMb * 1048576
        root.freeVramBytes = Math.max(0, root.totalVramBytes - root.usedVramBytes)
        root.temperatureC = temp
        root.timestamp = Date.now()
        root.gpuStatusChanged()
    }

    function start() {
        if (!root.running) { root.running = true; nvidiaSmiProc.running = true }
    }
    function stop() { root.running = false; nvidiaSmiProc.running = false }
    function getFreeVramPercent() {
        if (root.totalVramBytes <= 0) return null
        return (root.freeVramBytes / root.totalVramBytes) * 100
    }
    signal gpuStatusChanged()
}
