// OllamaAdapter.qml - Adapter for Ollama runtime
import QtQuick
import Quickshell.Io

RuntimeAdapterBase {
    id: root
    readonly property string id: "ollama"
    readonly property string name: "Ollama"

    // Injected dependencies
    property var config
    property var processRegistry

    // Reusable process for shell commands
    property Process shellProc: Process { command: ["sh", "-c", ""] }

    function refresh() {
        if (root.busy) return Promise.resolve()
        root.busy = true
        var endpoint = root.config && root.config.config && root.config.config.ollama
            ? root.config.config.ollama.endpoint : "http://localhost:11434"
        root.endpoint = endpoint
        root.port = parseInt(endpoint.split(":").pop()) || 11434
        root.lastError = ""
        var apiReachable = false

        return root.httpGet(endpoint + "/api/version")
            .then(function(versionData) {
                apiReachable = true
                root.installed = true
                root.version = versionData && versionData.version ? versionData.version : "unknown"
                return root.httpGet(endpoint + "/api/ps")
            })
            .then(function(psData) {
                var models = psData && Array.isArray(psData.models) ? psData.models : []
                root.loadedModels = models.map(function(m) {
                    var vram = m.size_vram !== undefined && m.size_vram !== null ? Number(m.size_vram) : null
                    var size = m.size !== undefined && m.size !== null ? Number(m.size) : null
                    return {
                        id: m.name,
                        name: m.name,
                        displayId: m.digest ? String(m.digest).slice(0, 12) : m.name,
                        modifiedAt: m.modified_at || null,
                        sizeBytes: size,
                        sizeHuman: root.formatSize(size),
                        vramUsageBytes: vram,
                        vramUsageHuman: vram !== null ? root.formatSize(vram) : null,
                        contextLength: m.context_length || null,
                        autoUnloadAt: m.expires_at || null,
                        sourceRuntime: "ollama",
                        isLoaded: true
                    }
                })
                return root.httpGet(endpoint + "/api/tags")
            })
            .then(function(tagsData) {
                var models = tagsData && Array.isArray(tagsData.models) ? tagsData.models : []
                root.availableModels = models.map(function(m) {
                    var size = m.size !== undefined && m.size !== null ? Number(m.size) : null
                    return {
                        id: m.name,
                        name: m.name,
                        displayId: m.digest ? String(m.digest).slice(0, 12) : m.name,
                        modifiedAt: m.modified_at || null,
                        sizeBytes: size,
                        sizeHuman: root.formatSize(size),
                        quantization: m.details ? (m.details.quantization_level || null) : null,
                        parameterCount: m.details ? (m.details.parameter_size || null) : null,
                        contextLength: null,
                        sourceRuntime: "ollama",
                        isLoaded: false
                    }
                })
                root.installed = true
                root.setState("running")
                root.busy = false
            })
            .catch(function(err) {
                root.clearRuntimeData()
                if (apiReachable) {
                    root.installed = true
                    root.endpoint = endpoint
                    root.port = parseInt(endpoint.split(":").pop()) || 11434
                    root.setState("running", "Model telemetry unavailable: " + err.message)
                    root.busy = false
                    return
                }
                root.version = null
                return root.checkExecutable("ollama").then(function(found) {
                    root.installed = found
                    root.setState(found ? "stopped" : "not-installed", found ? "" : "")
                    if (found) {
                        root.endpoint = endpoint
                        root.port = parseInt(endpoint.split(":").pop()) || 11434
                        return root.refreshCliInventory().then(function() { root.busy = false })
                    } else {
                        root.endpoint = null
                        root.port = 0
                    }
                    if (found && err && err.message) root.lastError = "API unavailable: " + err.message
                    root.busy = false
                })
            })
            .catch(function(err) {
                root.busy = false
                root.setState("error", err.message)
            })
    }

    function refreshCliInventory() {
        return new Promise(function(resolve) {
            var qml = 'import QtQuick; import Quickshell.Io; Process { id: p; property string output: ""; property var done: null; stdout: StdioCollector { waitForEnd: true; onStreamFinished: p.output = text }; onExited: function(code) { var cb = p.done; if (cb) cb(code === 0 ? p.output : ""); Qt.callLater(function() { p.destroy() }) } }'
            var proc = Qt.createQmlObject(qml, root)
            if (!proc) { resolve(); return }
            proc.done = function(raw) {
                var lines = String(raw || "").split("\\n")
                var inventory = []
                for (var i = 1; i < lines.length; i++) {
                    var match = lines[i].trim().match(/^(\\S+)\\s+(\\S+)\\s+([0-9.]+\\s+[KMGT]B)\\s+(.+)$/i)
                    if (!match) continue
                    var amount = Number(match[3].split(/\\s+/)[0])
                    var unit = match[3].split(/\\s+/)[1].toUpperCase()
                    var multiplier = unit === "KB" ? 1024 : unit === "MB" ? 1048576 : unit === "GB" ? 1073741824 : unit === "TB" ? 1099511627776 : 1
                    var bytes = amount * multiplier
                    inventory.push({ id: match[1], name: match[1], displayId: match[2], sizeBytes: bytes,
                        sizeHuman: root.formatSize(bytes), modifiedAt: match[4], sourceRuntime: "ollama", isLoaded: false })
                }
                root.availableModels = inventory
                resolve()
            }
            proc.command = ["ollama", "list"]
            proc.running = true
        })
    }

    function start() {
        if (root.busy || root.state === "running" || root.state === "starting") return Promise.resolve()
        root.busy = true
        root.setState("starting")

        var unitName = "aicard-ollama.service"
        var cmd = root.config.config.ollama.start_command
        if (!cmd) {
            cmd = "systemd-run --user --unit=" + unitName + " systemctl --user start ollama"
        }

        return new Promise(function(resolve, reject) {
            root.shellProc.command = ["sh", "-c", cmd]
            root.shellProc.running = true

            root.processRegistry.register("ollama", unitName, 0)

            var attempts = 0
            function pollReady() {
                if (attempts > 20) {
                    root.busy = false
                    root.setState("error", "Start timed out")
                    reject(new Error("Start timed out"))
                    return
                }
                attempts++
                root.httpGet(root.endpoint + "/api/version")
                    .then(function() {
                        root.busy = false
                        root.refresh().then(resolve)
                    })
                    .catch(function() {
                        Qt.callLater(pollReady, 500)
                    })
            }
            Qt.callLater(pollReady, 1000)
        })
    }

    function stop() {
        if (root.busy || root.state === "stopped" || root.state === "stopping" || root.state === "not-installed") return Promise.resolve()
        root.busy = true
        root.setState("stopping")

        var unitName = root.processRegistry.getUnit("ollama") || "aicard-ollama.service"
        var cmd = root.config.config.ollama.stop_command
        if (!cmd) {
            cmd = "systemctl --user stop " + unitName
        }

        return new Promise(function(resolve, reject) {
            root.shellProc.command = ["sh", "-c", cmd]
            root.shellProc.running = true

            var attempts = 0
            function pollStopped() {
                if (attempts > 20) {
                    root.busy = false
                    root.setState("error", "Stop timed out")
                    reject(new Error("Stop timed out"))
                    return
                }
                attempts++
                root.httpGet(root.endpoint + "/api/version")
                    .then(function() {
                        Qt.callLater(pollStopped, 500)
                    })
                    .catch(function() {
                        root.processRegistry.unregister("ollama")
                        root.busy = false
                        root.setState("stopped")
                        root.endpoint = null
                        root.version = null
                        root.loadedModels = []
                        resolve()
                    })
            }
            Qt.callLater(pollStopped, 500)
        })
    }

    function loadModel(name) {
        if (root.busy || root.state !== "running") return Promise.resolve()
        root.busy = true

        var data = JSON.stringify({ model: name, prompt: "", stream: false, keep_alive: -1 })
        return root.httpPost(root.endpoint + "/api/generate", data)
            .then(function() {
                root.busy = false
                return root.refresh()
            })
            .catch(function(err) {
                root.busy = false
                root.lastError = err.message
                throw err
            })
    }

    function unloadModel(name) {
        if (root.busy || root.state !== "running") return Promise.resolve()
        root.busy = true

        var data = JSON.stringify({ model: name, keep_alive: 0 })
        return root.httpPost(root.endpoint + "/api/generate", data)
            .then(function() {
                root.busy = false
                return root.refresh()
            })
            .catch(function(err) {
                root.busy = false
                root.lastError = err.message
                throw err
            })
    }
}

    function deleteModel(name) {
        if (root.busy) return Promise.resolve()
        root.busy = true
        return root.httpRequest("DELETE", root.endpoint + "/api/delete", JSON.stringify({ name: name }))
            .then(function() {
                root.busy = false
                return root.refresh()
            })
            .catch(function(err) {
                root.busy = false
                root.lastError = err.message
                throw err
            })
    }
