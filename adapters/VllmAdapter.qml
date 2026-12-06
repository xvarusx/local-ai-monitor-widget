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
        root.setState("not-installed")

        var profiles = root.config.config.vllm.profiles || []
        if (profiles.length === 0) {
            root.installed = false
            root.busy = false
            return Promise.resolve()
        }

        root.installed = true

        root.availableModels = profiles.map(function(profile) {
            return {
                id: profile.name,
                name: profile.name,
                sizeBytes: 0,
                sizeHuman: "profile",
                quantization: null,
                parameterCount: null,
                contextLength: null,
                sourceRuntime: "vllm",
                isLoaded: false
            }
        })

        var checks = []
        for (var i = 0; i < profiles.length; i++) {
            var profile = profiles[i]
            checks.push(
                root.httpGet("http://localhost:" + profile.port + "/health")
                    .then(function(data) {
                        root.currentProfile = profile.name
                        root.endpoint = "http://localhost:" + profile.port
                        root.port = profile.port
                        root.setState("running")
                        root.loadedModels = [{
                            id: profile.name,
                            name: profile.name,
                            sizeBytes: 0,
                            sizeHuman: "profile",
                            vramUsageBytes: 0,
                            contextLength: null,
                            sourceRuntime: "vllm",
                            isLoaded: true
                        }]
                    })
                    .catch(function() {})
            )
        }

        return Promise.all(checks)
            .then(function() {
                if (root.state !== "running") {
                    root.setState("stopped")
                    root.currentProfile = null
                    root.endpoint = null
                    root.port = 0
                    root.loadedModels = []
                }
                root.busy = false
            })
            .catch(function() {
                root.busy = false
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