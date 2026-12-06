import Quickshell
import Quickshell.Io
import QtQuick

// Config: loads settings.json for UI config and config.json for runtime config

Item {
    id: root
    visible: false
    width: 0
    height: 0

    // UI settings (from settings.json via Settings.qml)
    property var uiConfig

    // Runtime config (from config.json)
    readonly property string configPath: Quickshell.shellDir + "/config.json"

    FileView {
        id: configFile
        path: root.configPath
        watchChanges: true
        preload: true
        onLoaded: root.parseConfig(text())
        onFileChanged: root.parseConfig(text())
        onLoadFailed: {
            console.warn("Config: could not load config.json:", error)
            root.loadDefaults()
        }
    }

    // Default configuration
    function loadDefaults() {
        root.config = {
            ollama: { endpoint: "http://localhost:11434", start_command: "", stop_command: "" },
            lmstudio: { endpoint: "http://localhost:1234", cli_path: "~/.lmstudio/bin/lms" },
            vllm: { profiles: [] },
            ui: { poll_interval_open_ms: 2500, poll_interval_closed_ms: 10000, http_timeout_ms: 1500, vram_warning_threshold_percent: 80, monospace_font: "monospace" }
        }
    }

    property var config: ({})

    function parseConfig(raw) {
        var text = String(raw || "")
        if (!text) {
            root.loadDefaults()
            return
        }
        try {
            var parsed = JSON.parse(text)
            // Merge with defaults
            var merged = {
                ollama: { endpoint: "http://localhost:11434", start_command: "", stop_command: "" },
                lmstudio: { endpoint: "http://localhost:1234", cli_path: "~/.lmstudio/bin/lms" },
                vllm: { profiles: [] },
                ui: { poll_interval_open_ms: 2500, poll_interval_closed_ms: 10000, http_timeout_ms: 1500, vram_warning_threshold_percent: 80, monospace_font: "monospace" }
            }
            // Deep merge
            for (var section in parsed) {
                if (merged[section] && typeof parsed[section] === "object") {
                    for (var key in parsed[section]) {
                        merged[section][key] = parsed[section][key]
                    }
                }
            }
            root.config = merged
        } catch (e) {
            console.warn("Config: failed to parse config.json:", e)
            root.loadDefaults()
        }
    }

    Component.onCompleted: {
        configFile.reload()
    }
}