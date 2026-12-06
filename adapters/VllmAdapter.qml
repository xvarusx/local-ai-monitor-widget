// VllmAdapter.qml - Adapter for vLLM runtime (launch profiles)
import QtQuick
import Quickshell.Io

RuntimeAdapterBase {
    id: root
    readonly property string id: "vllm"
    readonly property string name: "vLLM"

    property var currentProfile: null

    // Injected dependencies
    property var config
    property var processRegistry

    // Reusable process for shell commands
    property Process shellProc: Process { command: ["sh", "-c", ""] }

    function refresh() {
        if (root.busy) return Promise.resolve()
        root.busy = true
        var profiles = root.config && root.config.config && root.config.config.vllm
            ? (root.config.config.vllm.profiles || []) : []
        root.lastError = ""
        root.clearRuntimeData()
        root.version = null

        if (profiles.length === 0) {
            return root.checkExecutable("vllm").then(function(found) {
                root.installed = found
                root.setState(found ? "stopped" : "not-installed")
                root.busy = false
            }).catch(function() {
                root.installed = false
                root.setState("not-installed")
                root.busy = false
            })
        }

        // Keep configured profiles separate from live model telemetry.
        root.availableModels = profiles.map(function(profile) {
            return {
                id: profile.name,
                name: profile.name,
                sizeBytes: null,
                sizeHuman: "profile",
                quantization: null,
                parameterCount: null,
                contextLength: null,
                sourceRuntime: "vllm",
                isLoaded: false
            }
        })

        var probes = profiles.map(function(profile) {
            return root.httpGet("http://127.0.0.1:" + Number(profile.port) + "/health")
                .then(function() {
                    return root.httpGet("http://127.0.0.1:" + Number(profile.port) + "/v1/models")
                        .then(function(modelResponse) {
                            var models = modelResponse && Array.isArray(modelResponse.data) ? modelResponse.data : []
                            return { profile: profile, models: models }
                        })
                        .catch(function() { return { profile: profile, models: [] } })
                })
                .catch(function() { return null })
        })

        return Promise.all(probes).then(function(results) {
            var active = null
            for (var i = 0; i < results.length; i++) {
                if (results[i]) { active = results[i]; break }
            }
            if (active) {
                root.installed = true
                root.currentProfile = active.profile.name
                root.endpoint = "http://127.0.0.1:" + Number(active.profile.port)
                root.port = Number(active.profile.port)
                root.loadedModels = active.models.map(function(model) {
                    return {
                        id: model.id || model.root || active.profile.name,
                        name: model.id || model.root || active.profile.name,
                        sizeBytes: null,
                        sizeHuman: "n/a",
                        vramUsageBytes: null,
                        vramUsageHuman: null,
                        contextLength: model.max_model_len || null,
                        sourceRuntime: "vllm",
                        isLoaded: true
                    }
                })
                root.setState("running")
                root.busy = false
                return
            }

            var checks = profiles.map(function(profile) {
                return root.checkExecutable(profile.command)
            })
            return Promise.all(checks).then(function(installedChecks) {
                var found = installedChecks.some(function(value) { return value })
                root.installed = found
                root.currentProfile = profiles.length ? profiles[0].name : null
                root.endpoint = found && profiles.length ? "http://127.0.0.1:" + Number(profiles[0].port) : null
                root.port = found && profiles.length ? Number(profiles[0].port) : 0
                root.availableModels = found ? root.availableModels : []
                root.setState(found ? "stopped" : "not-installed")
                root.busy = false
            })
        }).catch(function(err) {
            root.clearRuntimeData()
            root.busy = false
            root.setState("error", err.message)
        })
    }

    function start() {
        if (root.busy || root.state === "running" || root.state === "starting") return Promise.resolve()
        if (!root.currentProfile) {
            root.busy = false
            root.lastError = "No profile selected"
            return Promise.reject(new Error("No profile selected"))
        }

        var profile = null
        var profiles = root.config.config.vllm.profiles || []
        for (var i = 0; i < profiles.length; i++) {
            if (profiles[i].name === root.currentProfile) {
                profile = profiles[i]
                break
            }
        }
        if (!profile) {
            root.busy = false
            root.lastError = "Profile not found: " + root.currentProfile
            return Promise.reject(new Error("Profile not found"))
        }

        root.busy = true
        root.setState("starting")

        var unitName = "aicard-vllm-" + profile.name + ".service"
        var envStr = ""
        for (var key in (profile.env || {})) {
            envStr += key + "=" + profile.env[key] + " "
        }
        var cmd = envStr + "systemd-run --user --unit=" + unitName + " " + profile.command + " " + profile.args.join(" ")

        return new Promise(function(resolve, reject) {
            root.shellProc.command = ["sh", "-c", cmd]
            root.shellProc.running = true
            root.processRegistry.register("vllm", unitName, 0)

            var attempts = 0
            function pollReady() {
                if (attempts > 60) {
                    root.busy = false
                    root.setState("error", "Start timed out")
                    reject(new Error("Start timed out"))
                    return
                }
                attempts++
                root.httpGet("http://localhost:" + profile.port + "/health")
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

        var unitName = root.processRegistry.getUnit("vllm")
        if (!unitName) {
            root.busy = false
            root.setState("error", "No unit registered for vLLM")
            return Promise.reject(new Error("No unit registered"))
        }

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
                if (root.currentProfile) {
                    var profile = root.config.config.vllm.profiles.find(function(p) { return p.name === root.currentProfile })
                    if (profile) {
                        root.httpGet("http://localhost:" + profile.port + "/health")
                            .then(function() {
                                Qt.callLater(pollStopped, 500)
                            })
                            .catch(function() {
                                root.processRegistry.unregister("vllm")
                                root.busy = false
                                root.setState("stopped")
                                root.currentProfile = null
                                root.endpoint = null
                                root.port = 0
                                root.loadedModels = []
                                resolve()
                            })
                        return
                    }
                }
                root.processRegistry.unregister("vllm")
                root.busy = false
                root.setState("stopped")
                root.currentProfile = null
                root.endpoint = null
                root.port = 0
                root.loadedModels = []
                resolve()
            }
            Qt.callLater(pollStopped, 500)
        })
    }

    function loadModel(name) {
        if (root.busy || root.state !== "running") return Promise.resolve()
        root.busy = true
        root.lastError = "Not supported for vLLM"
        root.busy = false
        return Promise.reject(new Error("Not supported for vLLM"))
    }

    function unloadModel(name) {
        if (root.busy || root.state !== "running") return Promise.resolve()
        root.busy = true
        root.lastError = "Not supported for vLLM"
        root.busy = false
        return Promise.reject(new Error("Not supported for vLLM"))
    }

    // Helper to set current profile (called from UI)
    function setProfile(profileName) {
        root.currentProfile = profileName
    }
}