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
        root.setState("stopped")

        return new Promise(function(resolve) {
            root.httpGet(root.config.config.ollama.endpoint + "/api/version")
                .then(function(versionData) {
                    root.installed = true
                    root.version = versionData.version || "unknown"
                    root.endpoint = root.config.config.ollama.endpoint
                    root.port = parseInt(root.endpoint.split(":").pop()) || 11434

                    return root.httpGet(root.endpoint + "/api/ps")
                })
                .then(function(psData) {
                    root.loadedModels = (psData.models || []).map(function(m) {
                        return {
                            id: m.name,
                            name: m.name,
                            sizeBytes: m.size || 0,
                            sizeHuman: root.formatSize(m.size || 0),
                            vramUsageBytes: m.size_vram || 0,
                            vramUsageHuman: m.size_vram ? root.formatSize(m.size_vram) : null,
                            contextLength: m.context_length || null,
                            autoUnloadAt: m.expires_at || null,
                            sourceRuntime: "ollama",
                            isLoaded: true
                        }
                    })

                    return root.httpGet(root.endpoint + "/api/tags")
                })
                .then(function(tagsData) {
                    root.availableModels = (tagsData.models || []).map(function(m) {
                        return {
                            id: m.name,
                            name: m.name,
                            sizeBytes: m.size || 0,
                            sizeHuman: root.formatSize(m.size || 0),
                            quantization: m.details?.quantization_level || null,
                            parameterCount: m.details?.parameter_size || null,
                            contextLength: m.details?.context_length || null,
                            sourceRuntime: "ollama",
                            isLoaded: false
                        }
                    })

                    if (root.loadedModels.length > 0) {
                        root.setState("running")
                    } else {
                        root.setState("stopped")
                    }
                    root.busy = false
                    resolve()
                })
                .catch(function(err) {
                    root.busy = false
                    if (err.message.includes("Connection refused") || err.message.includes("Failed to connect")) {
                        root.installed = true
                        root.setState("stopped")
                    } else {
                        root.setState("error", err.message)
                    }
                    resolve()
                })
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