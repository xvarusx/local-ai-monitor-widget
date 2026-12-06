import QtQuick
import Quickshell.Io

// GpuMemory: long-lived nvidia-smi stream for GPU metrics

Item {
    id: root
    visible: false
    width: 0
    height: 0

    property int usedVramBytes: 0
    property int totalVramBytes: 0
    property int freeVramBytes: 0
    property int temperatureC: 0
    property int timestamp: 0

    property bool running: false

    property Process nvidiaSmi: Process {
        id: nvidiaSmiProc
        command: ["nvidia-smi", "--query-gpu=memory.used,memory.total,temperature.gpu", "--format=csv,noheader,nounits", "-lms", "2000"]
        stdout: SplitParser {
            splitMarker: "\n"
            onRead: function(line) {
                if (root.running) root.parseLine(line)
            }
        }
        onRunningChanged: {
            if (!nvidiaSmiProc.running && root.running) {
                Qt.callLater(function() { nvidiaSmiProc.running = true }, 5000)
            }
        }
    }

    function parseLine(line) {
        var parts = String(line).split(",")
        if (parts.length >= 3) {
            var used = parseInt(parts[0].trim()) * 1024 * 1024
            var total = parseInt(parts[1].trim()) * 1024 * 1024
            var temp = parseInt(parts[2].trim())
            if (!isNaN(used) && !isNaN(total) && !isNaN(temp)) {
                root.usedVramBytes = used
                root.totalVramBytes = total
                root.freeVramBytes = total - used
                root.temperatureC = temp
                root.timestamp = Date.now()
                root.gpuStatusChanged()
            }
        }
    }

    function start() {
        if (!root.running) {
            root.running = true
            nvidiaSmiProc.running = true
        }
    }

    function stop() {
        if (root.running) {
            root.running = false
            nvidiaSmiProc.running = false
        }
    }

    function getFreeVramPercent() {
        if (root.totalVramBytes === 0) return 100
        return (root.freeVramBytes / root.totalVramBytes) * 100
    }

    signal gpuStatusChanged()
}