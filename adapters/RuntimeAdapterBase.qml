// RuntimeAdapterBase.qml - shared runtime state and isolated HTTP requests
import QtQuick
import Quickshell.Io

Item {
    id: root
    visible: false
    width: 0
    height: 0

    readonly property string id: "base"
    readonly property string name: "Base Runtime"

    property bool installed: false
    property string state: "not-installed"
    property var endpoint: null
    property int port: 0
    property var version: null
    property var loadedModels: []
    property var availableModels: []
    property bool busy: false
    property bool actionBusy: false
    property string lastError: ""
    property var config

    Component {
        id: processFactory
        Process {
            id: processInstance
            property string capturedStdout: ""
            property string capturedStderr: ""
            property var completion: null
            stdout: StdioCollector { waitForEnd: true; onStreamFinished: processInstance.capturedStdout = text }
            stderr: StdioCollector { waitForEnd: true; onStreamFinished: processInstance.capturedStderr = text }
            onExited: function(code) {
                var callback = processInstance.completion
                if (callback) callback(code, processInstance.capturedStdout, processInstance.capturedStderr)
                Qt.callLater(function() { processInstance.destroy() })
            }
        }
    }

    function runProcess(command) {
        return new Promise(function(resolve, reject) {
            var proc = processFactory.createObject(root)
            if (!proc) {
                reject(new Error("Could not create process component"))
                return
            }
            proc.completion = function(code, stdout, stderr) {
                if (code === 0) resolve({ stdout: stdout || "", stderr: stderr || "", code: code })
                else reject(new Error(stderr || ("Process exited with code " + code)))
            }
            proc.command = command
            proc.running = true
        })
    }

    function formatSize(bytes) {
        if (bytes === null || bytes === undefined || !isFinite(Number(bytes)) || Number(bytes) < 0) return "unknown"
        var size = Number(bytes)
        if (size === 0) return "0 B"
        var units = ["B", "KB", "MB", "GB", "TB"]
        var i = 0
        while (size >= 1024 && i < units.length - 1) { size /= 1024; i++ }
        return size.toFixed(i === 0 ? 0 : 1) + " " + units[i]
    }

    function shellQuote(value) {
        return "'" + String(value).replace(/'/g, "'\\''") + "'"
    }

    // Detect a local executable independently from API availability. A runtime
    // can be installed but stopped, or its API can be running from another host.
    function checkExecutable(command) {
        if (!command) return Promise.resolve(false)
        var value = String(command)
        var check = value.indexOf("~/") === 0
            ? "test -x \"$HOME/" + value.slice(2) + "\""
            : "command -v " + root.shellQuote(value) + " >/dev/null 2>&1 || test -x " + root.shellQuote(value)
        return root.runProcess(["sh", "-lc", check]).then(function() { return true }).catch(function() { return false })
    }

    // Every request owns its Process and callbacks. This avoids the old shared
    // _pendingResolve/_pendingReject race when multiple requests overlap.
    function httpRequest(method, url, data, timeoutMs) {
        var timeout = timeoutMs || (root.config && root.config.config && root.config.config.ui ? root.config.config.ui.http_timeout_ms : 2500) || 2500
        var args = ["curl", "--silent", "--show-error", "--fail", "--max-time", String(Math.max(1, timeout / 1000))]
        if (method === "POST" || method === "DELETE") {
            args.push("-X", method, "-H", "Content-Type: application/json", "-d", data || "{}")
        }
        args.push(url)
        return root.runProcess(args).then(function(result) {
            var body = result.stdout
            if (body && body.length) {
                try { return JSON.parse(body) } catch (e) { return body }
            }
            return {}
        })
    }

    function httpGet(url, timeoutMs) { return root.httpRequest("GET", url, "", timeoutMs) }
    function httpPost(url, data, timeoutMs) { return root.httpRequest("POST", url, data, timeoutMs) }
    function httpDelete(url, data, timeoutMs) { return root.httpRequest("DELETE", url, data || "{}", timeoutMs) }
    function deleteModel(name) { return Promise.reject(new Error("Delete is not supported for " + root.name)) }

    function clearRuntimeData() {
        root.endpoint = null
        root.port = 0
        root.version = null
        root.loadedModels = []
        root.availableModels = []
    }

    function setState(newState, errorMsg) {
        root.state = newState
        root.lastError = errorMsg || ""
    }

    function refresh() { console.warn("refresh() not implemented for " + root.id); return Promise.resolve() }
    function start() { console.warn("start() not implemented for " + root.id); return Promise.reject(new Error("Not implemented")) }
    function stop() { console.warn("stop() not implemented for " + root.id); return Promise.reject(new Error("Not implemented")) }
    function loadModel(name) { console.warn("loadModel() not implemented for " + root.id); return Promise.reject(new Error("Not implemented")) }
    function unloadModel(name) { console.warn("unloadModel() not implemented for " + root.id); return Promise.reject(new Error("Not implemented")) }
}
