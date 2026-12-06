import QtQuick
import Quickshell.Io

// ProcessRegistry: tracks card-started processes/units (persists to JSON)

Item {
    id: root
    visible: false
    width: 0
    height: 0

    readonly property string registryPath: Quickshell.env("HOME") + "/.local/state/ai-card/process-registry.json"
    property var registry: ({})

    FileView {
        id: registryFile
        path: root.registryPath
        watchChanges: false
        preload: true
        onLoaded: root.load(text())
        onLoadFailed: root.initDefaults()
    }

    function initDefaults() {
        root.registry = ({})
        root.save()
    }

    function load(raw) {
        try {
            var parsed = JSON.parse(raw || "{}")
            if (parsed && typeof parsed === "object") {
                root.registry = parsed
            } else {
                root.initDefaults()
            }
        } catch (e) {
            root.initDefaults()
        }
    }

    // Helper processes for saving
    property Process mkdirProc: Process { command: ["mkdir", "-p", ""] }
    property Process writeFileProc: Process { command: ["sh", "-c", ""] }

    function save() {
        var dir = root.registryPath.replace(/\/[^\/]+$/, "")
        root.mkdirProc.command = ["mkdir", "-p", dir]
        root.mkdirProc.running = true
        var content = JSON.stringify(root.registry, null, 2)
        root.writeFileProc.command = ["sh", "-c", "cat > " + root.registryPath]
        root.writeFileProc.input = content
        root.writeFileProc.running = true
    }

    function register(runtimeId, unitName, pid) {
        root.registry[runtimeId] = { unit: unitName, pid: pid, startedAt: Date.now() }
        root.save()
    }

    function unregister(runtimeId) {
        delete root.registry[runtimeId]
        root.save()
    }

    function getUnit(runtimeId) {
        return root.registry[runtimeId] ? root.registry[runtimeId].unit : null
    }

    function getPid(runtimeId) {
        return root.registry[runtimeId] ? root.registry[runtimeId].pid : null
    }

    function getAll() {
        return root.registry
    }

    Component.onCompleted: registryFile.reload()
}