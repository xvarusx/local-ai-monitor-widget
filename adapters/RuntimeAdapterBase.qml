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
    property string lastError: ""
    property var config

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
        return new Promise(function(resolve) {
            var proc = Qt.createQmlObject('import QtQuick; import Quickshell.Io; Process { id: p; property var done: null; onExited: function(code) { var cb = p.done; if (cb) cb(code === 0); Qt.callLater(function() { p.destroy() }) } }', root)
            if (!proc) { resolve(false); return }
            proc.done = resolve
            var value = String(command)
            var check = value.indexOf("~/") === 0 ? "test -x \"$HOME/" + value.slice(2) + "\"" : "command -v " + root.shellQuote(value) + " >/dev/null 2>&1 || test -x " + root.shellQuote(value)
            proc.command = ["sh", "-lc", check]
            proc.running = true
        })
    }

    // Every request owns its Process and callbacks. This avoids the old shared
    // _pendingResolve/_pendingReject race when multiple requests overlap.
    function httpRequest(method, url, data, timeoutMs) {
        var timeout = timeoutMs || (root.config && root.config.config && root.config.config.ui ? root.config.config.ui.http_timeout_ms : 2500) || 2500
        return new Promise(function(resolve, reject) {
            var qml = 'import QtQuick; import Quickshell.Io; Process { id: p; property string output: ""; property string errors: ""; property var done: null; property var fail: null; stdout: StdioCollector { waitForEnd: true; onStreamFinished: p.output = text }; stderr: StdioCollector { waitForEnd: true; onStreamFinished: p.errors = text }; onExited: function(code) { var ok = code === 0; var body = p.output; var err = p.errors; var yes = p.done; var no = p.fail; if (ok) { if (body && body.length) { try { body = JSON.parse(body) } catch (e) {} } else body = {}; if (yes) yes(body) } else { if (no) no(new Error(err || "HTTP request failed (curl exit " + code + ")")) } Qt.callLater(function() { p.destroy() }) } }'
            var proc = Qt.createQmlObject(qml, root)
            if (!proc) { reject(new Error("Could not create HTTP process")); return }
            proc.done = resolve
            proc.fail = reject
            var args = ["curl", "--silent", "--show-error", "--fail", "--max-time", String(Math.max(1, timeout / 1000)), url]
            if (method === "POST") args = ["curl", "--silent", "--show-error", "--fail", "--max-time", String(Math.max(1, timeout / 1000)), "-X", "POST", "-H", "Content-Type: application/json", "-d", data || "{}", url]\n            else if (method === "DELETE") args = ["curl", "--silent", "--show-error", "--fail", "--max-time", String(Math.max(1, timeout / 1000)), "-X", "DELETE", "-H", "Content-Type: application/json", "-d", data || "{}", url]
            proc.command = args
            proc.running = true
        })
    }

    function httpGet(url, timeoutMs) { return root.httpRequest("GET", url, "", timeoutMs) }
    function httpPost(url, data, timeoutMs) { return root.httpRequest("POST", url, data, timeoutMs) }\n    function httpDelete(url, data, timeoutMs) { return root.httpRequest("DELETE", url, data || "{}", timeoutMs) }\n    function deleteModel(name) { return Promise.reject(new Error("Delete is not supported for " + root.name)) }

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
