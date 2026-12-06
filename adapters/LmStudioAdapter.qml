// LmStudioAdapter.qml - Adapter for LM Studio runtime
import QtQuick
import Quickshell.Io

RuntimeAdapterBase {
    id: root
    readonly property string id: "lmstudio"
    readonly property string name: "LM Studio"

    property string cliPath: "~/.lmstudio/bin/lms"

    // Injected dependencies
    property var config
    property var processRegistry

    // Reusable processes
    property Process shellProc: Process { command: ["sh", "-c", ""] }

    // Read optional local inventory through the configured LM Studio CLI.
    // API model listings only include models currently served by the server.
    function runCli(subcommand) {
        var cli = String(root.cliPath || "~/.lmstudio/bin/lms")
        var executable = cli.indexOf("~/") === 0 ? '"$HOME/' + cli.slice(2) + '"' : root.shellQuote(cli)
        return root.runProcess(["sh", "-lc", executable + " " + subcommand])
            .then(function(result) { return result.stdout })
            .catch(function(err) {
                console.warn("LM Studio CLI failed:", err.message)
                return ""
            })
    }

    function refresh() {
        if (root.busy) return Promise.resolve()
        root.busy = true
        var endpoint = root.config && root.config.config && root.config.config.lmstudio
            ? root.config.config.lmstudio.endpoint : "http://localhost:1234"
        var cli = root.config && root.config.config && root.config.config.lmstudio
            ? (root.config.config.lmstudio.cli_path || root.cliPath) : root.cliPath
        root.cliPath = cli
        root.endpoint = endpoint
        root.port = parseInt(endpoint.split(":").pop()) || 1234
        root.lastError = ""

        // /v1/models is the authoritative server-health check. An installed
        // LM Studio app with its server stopped must not show stale model data.
        return root.httpGet(endpoint + "/v1/models")
            .then(function(response) {
                var models = response && Array.isArray(response.data) ? response.data
                    : (response && Array.isArray(response.models) ? response.models : [])
                root.loadedModels = models.map(function(m) {
                    return {
                        id: m.id || m.name,
                        name: m.id || m.name,
                        sizeBytes: null,
                        sizeHuman: "n/a",
                        vramUsageBytes: null,
                        vramUsageHuman: null,
                        contextLength: m.context_length || null,
                        autoUnloadAt: null,
                        sourceRuntime: "lmstudio",
                        isLoaded: true
                    }
                })
                root.availableModels = root.loadedModels.slice(0)
                root.installed = true
                root.version = response && response.version ? response.version : null
                root.setState("running")
                return root.runCli("ls --json").then(function(raw) {
                    try {
                        var inventory = JSON.parse(raw || "[]")
                        if (!Array.isArray(inventory) && inventory && Array.isArray(inventory.models))
                            inventory = inventory.models
                        if (Array.isArray(inventory)) {
                            root.availableModels = inventory.map(function(m) {
                                var size = m.sizeBytes !== undefined && m.sizeBytes !== null ? Number(m.sizeBytes) : null
                                return {
                                    id: m.modelKey || m.name,
                                    name: m.displayName || m.modelKey || m.name,
                                    sizeBytes: size,
                                    sizeHuman: root.formatSize(size),
                                    quantization: m.quantization ? (m.quantization.name || m.quantization) : null,
                                    parameterCount: m.paramsString || null,
                                    contextLength: null,
                                    sourceRuntime: "lmstudio",
                                    isLoaded: root.loadedModels.some(function(loaded) { return loaded.id === (m.modelKey || m.name) })
                                }
                            })
                        }
                    } catch (e) {
                        console.warn("LM Studio: could not parse lms ls --json:", e)
                    }
                    root.busy = false
                })
            })
            .catch(function(apiError) {
                return root.checkExecutable(cli).then(function(found) {
                    if (!found) return root.checkExecutable("lms")
                    return true
                }).then(function(found) {
                    root.clearRuntimeData()
                    root.installed = found
                    root.version = null
                    if (found) {
                        root.endpoint = endpoint
                        root.port = parseInt(endpoint.split(":").pop()) || 1234
                        root.setState("stopped")
                        root.lastError = "LM Studio server is not responding"
                        return root.runCli("ls --json").then(function(raw) {
                            try {
                                var inventory = JSON.parse(raw || "[]")
                                if (!Array.isArray(inventory) && inventory && Array.isArray(inventory.models)) inventory = inventory.models
                                if (Array.isArray(inventory)) {
                                    root.availableModels = inventory.map(function(m) {
                                        var size = m.sizeBytes !== undefined && m.sizeBytes !== null ? Number(m.sizeBytes) : null
                                        return { id: m.modelKey || m.name, name: m.displayName || m.modelKey || m.name,
                                            displayId: m.modelKey || m.name, sizeBytes: size, sizeHuman: root.formatSize(size),
                                            modifiedAt: m.modifiedAt || m.updatedAt || null,
                                            quantization: m.quantization ? (m.quantization.name || m.quantization) : null,
                                            parameterCount: m.paramsString || null, sourceRuntime: "lmstudio", isLoaded: false }
                                    })
                                }
                            } catch (e) { console.warn("LM Studio: could not parse offline model inventory:", e) }
                            root.busy = false
                        })
                    } else {
                        root.endpoint = null
                        root.port = 0
                        root.setState("not-installed")
                        root.lastError = ""
                    }
                    root.busy = false
                })
            })
            .catch(function(err) {
                root.clearRuntimeData()
                root.busy = false
                root.setState("error", err.message)
            })
    }

    function start() {
        if (root.busy || root.state === "running" || root.state === "starting") return Promise.resolve()
        root.busy = true
        root.setState("starting")

        var unitName = "aicard-lmstudio.service"
        var cmd = "systemd-run --user --unit=" + unitName + " " + cliPath + " server start"

        return new Promise(function(resolve, reject) {
            root.shellProc.command = ["sh", "-c", cmd]
            root.shellProc.running = true
            root.processRegistry.register("lmstudio", unitName, 0)

            var attempts = 0
            function pollReady() {
                if (attempts > 40) {
                    root.busy = false
                    root.setState("error", "Start timed out")
                    reject(new Error("Start timed out"))
                    return
                }
                attempts++
                root.httpGet(root.endpoint + "/v1/models")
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

        var unitName = root.processRegistry.getUnit("lmstudio") || "aicard-lmstudio.service"
        var cmd = "systemctl --user stop " + unitName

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
                root.httpGet(root.endpoint + "/v1/models")
                    .then(function() {
                        Qt.callLater(pollStopped, 500)
                    })
                    .catch(function() {
                        root.processRegistry.unregister("lmstudio")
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
        var cli = String(root.cliPath || "~/.lmstudio/bin/lms")
        var executable = cli.indexOf("~/") === 0 ? '"$HOME/' + cli.slice(2) + '"' : root.shellQuote(cli)
        return root.runProcess(["sh", "-lc", executable + " load " + root.shellQuote(name)])
            .then(function() { root.busy = false; return root.refresh() })
            .catch(function(err) { root.busy = false; root.lastError = err.message; throw err })
    }

    function unloadModel(name) {
        if (root.busy || root.state !== "running") return Promise.resolve()
        root.busy = true
        var cli = String(root.cliPath || "~/.lmstudio/bin/lms")
        var executable = cli.indexOf("~/") === 0 ? '"$HOME/' + cli.slice(2) + '"' : root.shellQuote(cli)
        return root.runProcess(["sh", "-lc", executable + " unload " + root.shellQuote(name)])
            .then(function() { root.busy = false; return root.refresh() })
            .catch(function(err) { root.busy = false; root.lastError = err.message; throw err })
    }
}
