import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import QtQuick
import "./theme"
import "./ui"
import "./adapters"

Scope {
    id: root

    Theme { id: theme }
    Settings { id: settings }
    Config { id: config }
    Poller { id: poller; config: config }
    GpuMemory { id: gpuMemory }
    ProcessRegistry { id: processRegistry }

    // Adapters
    OllamaAdapter { id: ollamaAdapter; config: config; processRegistry: processRegistry }
    LmStudioAdapter { id: lmstudioAdapter; config: config; processRegistry: processRegistry }
    VllmAdapter { id: vllmAdapter; config: config; processRegistry: processRegistry }

    Component.onCompleted: {
        poller.registerAdapter(ollamaAdapter)
        poller.registerAdapter(lmstudioAdapter)
        poller.registerAdapter(vllmAdapter)
    }

    property bool themeReady: theme.ready

    PanelWindow {
        id: window

        screen: settings.selectedScreen

        WlrLayershell.namespace: "ai-card"
        WlrLayershell.layer: WlrLayer.Bottom

        anchors {
            top: settings.corner.startsWith("top-")
            bottom: settings.corner.startsWith("bottom-")
            left: settings.corner.endsWith("-left")
            right: settings.corner.endsWith("-right")
        }

        margins {
            top: settings.corner.startsWith("top-") ? settings.offsetY : 0
            bottom: settings.corner.startsWith("bottom-") ? settings.offsetY : 0
            left: settings.corner.endsWith("-left") ? settings.offsetX : 0
            right: settings.corner.endsWith("-right") ? settings.offsetX : 0
        }

        implicitWidth: settings.widgetWidth
        implicitHeight: settings.widgetHeight

        color: "transparent"
        exclusiveZone: 0
        focusable: false
        visible: settings.selectedScreen !== null && themeReady

        // Scrollable content keeps all runtime cards reachable on smaller screens.
        Flickable {
            id: cardScroll
            anchors.fill: parent
            anchors.margins: 10
            contentWidth: width
            contentHeight: cardColumn.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            Column {
                id: cardColumn
                width: cardScroll.width
                spacing: theme.spacingMd

            // VRAM Bar at top
            VramBar {
                id: vramBar
                width: parent.width
                usedVram: gpuMemory.usedVramBytes
                totalVram: gpuMemory.totalVramBytes
                temperature: gpuMemory.temperatureC
                theme: theme
            }

            // Runtime sections
            RuntimeSection {
                id: ollamaSection
                width: parent.width
                adapter: ollamaAdapter
                gpuMemory: gpuMemory
                config: config
                theme: theme
                onStart: function(ad) { return startRuntime(ad) }
                onStop: function(ad) { return stopRuntime(ad) }
                onLoadModel: function(ad, modelId) { return loadModel(ad, modelId) }
                onUnloadModel: function(ad, modelId) { return unloadModel(ad, modelId) }
            }

            RuntimeSection {
                id: lmstudioSection
                width: parent.width
                adapter: lmstudioAdapter
                gpuMemory: gpuMemory
                config: config
                theme: theme
                onStart: function(ad) { return startRuntime(ad) }
                onStop: function(ad) { return stopRuntime(ad) }
                onLoadModel: function(ad, modelId) { return loadModel(ad, modelId) }
                onUnloadModel: function(ad, modelId) { return unloadModel(ad, modelId) }
            }

            RuntimeSection {
                id: vllmSection
                width: parent.width
                adapter: vllmAdapter
                gpuMemory: gpuMemory
                config: config
                theme: theme
                onStart: function(ad) { return startRuntime(ad) }
                onStop: function(ad) { return stopRuntime(ad) }
                onLoadModel: function(ad, modelId) { return loadModel(ad, modelId) }
                onUnloadModel: function(ad, modelId) { return unloadModel(ad, modelId) }
            }
            }
        }
    }

    // Start GPU memory stream when theme is ready
    Timer {
        running: themeReady
        repeat: false
        interval: 0
        onTriggered: {
            gpuMemory.start()
            poller.setCardOpen(true)
            poller.refreshAll()
        }
    }

    // Monitor window visibility via a timer (PanelWindow doesn't expose onVisibleChanged)
    Timer {
        interval: 500
        running: true
        repeat: true
        property bool lastVisible: window.visible
        onTriggered: {
            if (window.visible !== lastVisible) {
                lastVisible = window.visible
                if (!window.visible) {
                    gpuMemory.stop()
                    poller.setCardOpen(false)
                } else {
                    gpuMemory.start()
                    poller.setCardOpen(true)
                    poller.refreshAll()
                }
            }
        }
    }

    function startRuntime(adapter) {
        return adapter.start().catch(function(err) {
            showToast("Failed to start " + adapter.name + ": " + err.message, "error")
        })
    }

    function stopRuntime(adapter) {
        return adapter.stop().catch(function(err) {
            showToast("Failed to stop " + adapter.name + ": " + err.message, "error")
        })
    }

    function loadModel(adapter, modelId) {
        return adapter.loadModel(modelId).catch(function(err) {
            showToast("Failed to load model: " + err.message, "error")
        })
    }

    function unloadModel(adapter, modelId) {
        return adapter.unloadModel(modelId).catch(function(err) {
            showToast("Failed to unload model: " + err.message, "error")
        })
    }

    // Toast for notifications
    Toast {
        id: toast
        theme: theme
    }

    function showToast(message, type) {
        toast.show(message, type)
    }

    // IPC handler for external control
    IpcHandler {
        target: "ai-card"

        function show(): void { window.visible = true }
        function hide(): void { window.visible = false }
        function toggle(): void { window.visible = !window.visible }
        function refresh(): void { poller.refreshAll() }
    }
}