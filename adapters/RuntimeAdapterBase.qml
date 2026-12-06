// RuntimeAdapterBase.qml - Abstract base for runtime adapters
import QtQuick
import Quickshell.Io

Item {
    id: root
    visible: false
    width: 0
    height: 0

    // Immutable identity - MUST be overridden by concrete adapters
    readonly property string id: "base"
    readonly property string name: "Base Runtime"

    // Reactive state
    property bool installed: false
    property string state: "not-installed"
    property var endpoint: null
    property int port: 0
    property var version: null
    property var loadedModels: []
    property var availableModels: []
    property bool busy: false
    property string lastError: ""

    // Config reference (injected)
    property var config

    property var _pendingResolve: null
    property var _pendingReject: null

    // Helper: human-readable size
    function formatSize(bytes) {
        if (!bytes || bytes === 0) return "0 B"
        var units = ["B", "KB", "MB", "GB", "TB"]
        var i = 0
        var size = bytes
        while (size >= 1024 && i < units.length - 1) {
            size /= 1024
            i++
        }
        return size.toFixed(i === 0 ? 0 : 1) + " " + units[i]
    }

    // Helper: format timestamp to relative time
    function formatAutoUnload(isoString) {
        if (!isoString) return null
        var target = new Date(isoString).getTime()
        var now = Date.now()
        var diff = target - now
        if (diff <= 0) return "expired"
        var minutes = Math.floor(diff / 60000)
        var hours = Math.floor(minutes / 60)
        if (hours > 0) return hours + "h " + (minutes % 60) + "m"
        return minutes + "m"
    }

    // Abstract methods - MUST be overridden
    function refresh() {
        console.warn("RuntimeAdapterBase.refresh() not implemented for " + root.id)
    }

    function start() {
        console.warn("RuntimeAdapterBase.start() not implemented for " + root.id)
    }

    function stop() {
        console.warn("RuntimeAdapterBase.stop() not implemented for " + root.id)
    }

    function loadModel(name) {
        console.warn("RuntimeAdapterBase.loadModel() not implemented for " + root.id)
    }

    function unloadModel(name) {
        console.warn("RuntimeAdapterBase.unloadModel() not implemented for " + root.id)
    }

    // Create a curl process dynamically
    function createCurlProcess(cmdArgs) {
        var proc = Qt.createQmlObject('import QtQuick; import Quickshell.Io; Process { command: []; stdout: StdioCollector { waitForEnd: true; onStreamFinished: { if (root._pendingResolve) root._pendingResolve(JSON.parse(text)) } catch (e) { if (root._pendingReject) root._pendingReject(new Error("Invalid JSON: " + e.message)) } }; stderr: StdioCollector { waitForEnd: true; onStreamFinished: { if (text && text.length > 0 && root._pendingReject) root._pendingReject(new Error("curl stderr: " + text)) } } }', root)
        if (proc) {
            proc.command = cmdArgs
            return proc
        }
        return null
    }

    // Common HTTP helper using Process + curl
    function httpGet(url, timeoutMs) {
        var t = timeoutMs || (config ? config.config.ui.http_timeout_ms : 1500) || 1500
        return new Promise(function(resolve, reject) {
            root._pendingResolve = resolve
            root._pendingReject = reject
            var proc = createCurlProcess(["curl", "-s", "-m", String(t / 1000).toFixed(1), url])
            if (proc) proc.running = true
        })
    }

    function httpPost(url, data, timeoutMs) {
        var t = timeoutMs || (config ? config.config.ui.http_timeout_ms : 1500) || 1500
        return new Promise(function(resolve, reject) {
            root._pendingResolve = resolve
            root._pendingReject = reject
            var proc = createCurlProcess(["curl", "-s", "-m", String(t / 1000).toFixed(1), "-X", "POST", "-H", "Content-Type: application/json", "-d", data, url])
            if (proc) proc.running = true
        })
    }

    // State transition helpers
    function setState(newState, errorMsg) {
        root.state = newState
        if (errorMsg) root.lastError = errorMsg
        else if (newState !== "error") root.lastError = null
    }
}