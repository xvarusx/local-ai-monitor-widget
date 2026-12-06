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

    function refresh() {
        if (root.busy) return Promise.resolve()
        root.busy = true
        root.setState("stopped")

        // Run lms ls --json via shell
        return new Promise(function(resolveLs) {
            var proc = Qt.createQmlObject('import QtQuick; import Quickshell.Io; Process { command: []; stdout: StdioCollector { waitForEnd: true; onStreamFinished: { resolveLs(text) } } }', root)
            if (proc) {
                proc.command = ["sh", "-c", cliPath + " ls --json"]
                proc.running = true
            }
        })
        .then(function(lsText) {
            try {
                var lsData = JSON.parse(lsText)
                root.availableModels = (lsData || []).map(function(m) {
                    return {
                        id: m.modelKey || m.name,
                        name: m.displayName || m.modelKey || m.name,
                        sizeBytes: m.sizeBytes || 0,
                        sizeHuman: m.sizeBytes ? root.formatSize(m.sizeBytes) : "unknown",
                        quantization: m.quantization?.name || null,
                        parameterCount: m.paramsString || null,
                        contextLength: null,
                        sourceRuntime: "lmstudio",
                        isLoaded: false
                    }
                })
            } catch (e) {
                root.availableModels = []
            }

            // Get loaded models from lms ps --json
            return new Promise(function(resolvePs) {
                var proc = Qt.createQmlObject('import QtQuick; import Quickshell.Io; Process { command: []; stdout: StdioCollector { waitForEnd: true; onStreamFinished: { resolvePs(text) } } }', root)
                if (proc) {
                    proc.command = ["sh", "-c", cliPath + " ps --json"]
                    proc.running = true
                }
            })
        })
        .then(function(psText) {
            try {
                var psData = JSON.parse(psText)
                root.loadedModels = (psData || []).map(function(m) {
                    return {
                        id: m.modelKey || m.name,
                        name: m.modelKey || m.name,
                        sizeBytes: m.sizeBytes || 0,
                        sizeHuman: m.sizeBytes ? root.formatSize(m.sizeBytes) : "unknown",
                        vramUsageBytes: m.vramUsage || 0,
                        vramUsageHuman: m.vramUsage ? root.formatSize(m.vramUsage) : null,
                        contextLength: m.contextLength || null,
                        autoUnloadAt: null,
                        sourceRuntime: "lmstudio",
                        isLoaded: true
                    }
                })
            } catch (e) {
                root.loadedModels = []
            }

            // Check server endpoint for running state
            return root.httpGet(root.config.config.lmstudio.endpoint + "/v1/models")
        })
        .then(function(modelsData) {
            root.installed = true
            root.endpoint = root.config.config.lmstudio.endpoint
            root.port = 1234
            root.version = "unknown"

            if (root.loadedModels.length > 0) {
                root.setState("running")
            } else {
                root.httpGet(root.config.config.lmstudio.endpoint + "/v1/models")
                    .then(function() { root.setState("running") })
                    .catch(function() { root.setState("stopped") })
            }
            root.busy = false
        })
        .catch(function(err) {
            root.busy = false
            if (err.message.includes("Connection refused") || err.message.includes("Failed to connect")) {
                root.installed = true
                root.setState("stopped")
            } else {
                root.setState("error", err.message)
            }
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

        return new Promise(function(resolve, reject) {
            var proc = Qt.createQmlObject('import QtQuick; import Quickshell.Io; Process { command: []; stdout: StdioCollector { waitForEnd: true; onStreamFinished: { resolve(text) } }; stderr: StdioCollector { waitForEnd: true; onStreamFinished: { if (text && text.length > 0) reject(new Error(text)) } } }', root)
            if (proc) {
                proc.command = ["sh", "-c", cliPath + " load " + name]
                proc.running = true
            }
        })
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

        return new Promise(function(resolve, reject) {
            var proc = Qt.createQmlObject('import QtQuick; import Quickshell.Io; Process { command: []; stdout: StdioCollector { waitForEnd: true; onStreamFinished: { resolve(text) } }; stderr: StdioCollector { waitForEnd: true; onStreamFinished: { if (text && text.length > 0) reject(new Error(text)) } } }', root)
            if (proc) {
                proc.command = ["sh", "-c", cliPath + " unload " + name]
                proc.running = true
            }
        })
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