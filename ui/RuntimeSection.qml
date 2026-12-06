import QtQuick
import QtQuick.Controls 2.15

Item {
    id: root
    property var adapter: null
    property var gpuMemory: null
    property var config: null
    property var onStart: null
    property var onStop: null
    property var onLoadModel: null
    property var onUnloadModel: null
    property var theme

    readonly property color surface: theme ? theme.surface : "#13141c"
    readonly property color background: theme ? theme.background : "#1a1b26"
    readonly property color borderColor: theme ? theme.border : "#292e42"
    readonly property color foreground: theme ? theme.foreground : "#c0caf5"
    readonly property color muted: theme ? theme.muted : "#565f89"
    readonly property string fontFamily: theme ? theme.fontFamily : "sans-serif"
    readonly property int titleSize: theme ? theme.fontSizeTitle : 14
    readonly property int bodySize: theme ? theme.fontSizeBody : 12
    readonly property int captionSize: theme ? theme.fontSizeCaption : 10
    readonly property int radius: theme ? theme.radius : 8

    property bool modelsExpanded: false
    property var _vramWarningAction: null
    property string _vramWarningText: ""
    property bool _showVramWarning: false

    width: parent ? parent.width : 360
    implicitHeight: cardContent.implicitHeight + 24
    height: implicitHeight

    Rectangle {
        anchors.fill: parent
        color: surface
        border.color: borderColor
        border.width: 1
        radius: root.radius
    }

    Column {
        id: cardContent
        anchors.fill: parent
        anchors.margins: 12
        spacing: 10

        Row {
            width: parent.width
            spacing: 8

            Column {
                width: Math.max(0, parent.width - status.width - 8)
                spacing: 3
                Text {
                    text: root.adapter ? root.adapter.name : "Runtime"
                    color: foreground
                    font.family: fontFamily
                    font.pixelSize: titleSize
                    font.weight: Font.DemiBold
                }
                Text {
                    width: parent.width
                    text: root.adapter && root.adapter.endpoint ? root.adapter.endpoint : (root.adapter && root.adapter.state === "not-installed" ? "Runtime not detected" : "Configured endpoint")
                    color: muted
                    font.family: fontFamily
                    font.pixelSize: captionSize
                    elide: Text.ElideMiddle
                }
            }

            StatusDot {
                id: status
                width: 88
                height: 24
                state: root.adapter ? root.adapter.state : "not-installed"
                label: state === "not-installed" ? "Missing" : state === "running" ? "Online" : state === "stopped" ? "Offline" : state === "error" ? "Error" : state
                theme: root.theme
            }
        }

        Row {
            width: parent.width
            spacing: 8
            Text {
                width: parent.width - startButton.width - 8
                anchors.verticalCenter: parent.verticalCenter
                text: root.adapter && root.adapter.version ? "Version " + root.adapter.version : (root.adapter && root.adapter.lastError ? root.adapter.lastError : "Runtime status")
                color: muted
                font.family: fontFamily
                font.pixelSize: captionSize
                elide: Text.ElideRight
            }
            ActionButton {
                id: startButton
                width: 76
                height: 28
                visible: root.adapter && root.adapter.state !== "not-installed" && root.adapter.state !== "error"
                text: root.adapter && root.adapter.state === "running" ? "Stop" : "Start"
                busy: root.adapter ? root.adapter.busy : false
                theme: root.theme
                onAction: function() {
                    if (!root.adapter) return
                    if (root.adapter.state === "running") {
                        if (root.onStop) return root.onStop(root.adapter)
                    } else {
                        if (root.checkVramForStart()) return
                        if (root.onStart) return root.onStart(root.adapter)
                    }
                }
            }
        }

        Rectangle { width: parent.width; height: 1; color: borderColor; opacity: 0.7 }

        Text {
            text: "LOADED MODELS"
            color: muted
            font.family: fontFamily
            font.pixelSize: captionSize
            font.weight: Font.Bold
        }

        Repeater {
            model: root.adapter ? root.adapter.loadedModels : []
            delegate: ModelRow {
                width: cardContent.width
                model: modelData
                isLoaded: true
                showAction: true
                theme: root.theme
                onAction: function(modelId, action) {
                    if (action === "unload" && root.onUnloadModel) return root.onUnloadModel(root.adapter, modelId)
                }
            }
        }

        Text {
            visible: !root.adapter || !root.adapter.loadedModels || root.adapter.loadedModels.length === 0
            text: root.adapter && root.adapter.state === "running" ? "No models currently loaded" : "No live model data"
            color: muted
            font.family: fontFamily
            font.pixelSize: captionSize
        }

        Rectangle { width: parent.width; height: 1; color: borderColor; opacity: 0.7 }

        Item {
            width: parent.width
            height: 18
            Row {
                anchors.fill: parent
                spacing: 8
                Text {
                    text: "LOCAL MODELS"
                    color: muted
                    font.family: fontFamily
                    font.pixelSize: captionSize
                    font.weight: Font.Bold
                    anchors.verticalCenter: parent.verticalCenter
                }
                Text {
                    text: root.modelsExpanded ? "Hide" : "Show"
                    color: theme ? theme.accent : "#7aa2f7"
                    font.family: fontFamily
                    font.pixelSize: captionSize
                    anchors.verticalCenter: parent.verticalCenter
                }
            }
            MouseArea {
                anchors.fill: parent
                onClicked: root.modelsExpanded = !root.modelsExpanded
            }
        }

        Column {
            width: parent.width
            spacing: 6
            visible: root.modelsExpanded
            Repeater {
                model: root.adapter ? root.adapter.availableModels : []
                delegate: ModelRow {
                    width: cardContent.width
                    model: modelData
                    isLoaded: false
                    showAction: root.adapter && root.adapter.id !== "vllm" && root.adapter.state === "running"
                    theme: root.theme
                    onAction: function(modelId, action) {
                        if (action === "load" && root.onLoadModel) {
                            if (root.checkVramForLoad(modelData)) return
                            return root.onLoadModel(root.adapter, modelId)
                        }
                    }
                }
            }
            Text {
                visible: !root.adapter || !root.adapter.availableModels || root.adapter.availableModels.length === 0
                text: root.adapter && root.adapter.state === "not-installed" ? "Runtime is not installed" : "No model inventory available"
                color: muted
                font.family: fontFamily
                font.pixelSize: captionSize
            }
        }
    }

    ConfirmButton {
        anchors.centerIn: parent
        width: Math.min(parent.width - 24, 360)
        visible: root._showVramWarning
        warningText: root._vramWarningText
        confirmText: "Confirm VRAM risk"
        theme: root.theme
        onConfirm: {
            var action = root._vramWarningAction
            root._vramWarningAction = null
            root._showVramWarning = false
            if (action) action()
        }
    }

    function estimateRuntimeVram() {
        switch (root.adapter ? root.adapter.id : "") {
            case "ollama": return 1.5 * 1024 * 1024 * 1024
            case "lmstudio": return 1.0 * 1024 * 1024 * 1024
            case "vllm": return 2.0 * 1024 * 1024 * 1024
            default: return 1.5 * 1024 * 1024 * 1024
        }
    }

    function checkVramForStart() {
        if (!root.gpuMemory || !root.config || root.gpuMemory.totalVramBytes <= 0) return false
        var free = root.gpuMemory.freeVramBytes
        var threshold = Number(root.config.config.ui.vram_warning_threshold_percent || 80)
        var estimated = root.estimateRuntimeVram()
        if (estimated > free * threshold / 100) {
            root.showVramWarning(estimated, "start", null)
            return true
        }
        return false
    }

    function checkVramForLoad(model) {
        if (!root.gpuMemory || !root.config || root.gpuMemory.totalVramBytes <= 0) return false
        var free = root.gpuMemory.freeVramBytes
        var threshold = Number(root.config.config.ui.vram_warning_threshold_percent || 80)
        // Disk model size is not a reliable estimate of VRAM allocation.
        var estimated = root.estimateRuntimeVram()
        if (estimated > free * threshold / 100) {
            root.showVramWarning(estimated, "load", model)
            return true
        }
        return false
    }

    function showVramWarning(estimated, type, model) {
        var usedGB = (root.gpuMemory.usedVramBytes / 1073741824).toFixed(1)
        var totalGB = (root.gpuMemory.totalVramBytes / 1073741824).toFixed(1)
        var neededGB = (estimated / 1073741824).toFixed(1)
        root._vramWarningText = "GPU memory: " + usedGB + " / " + totalGB + " GB. Estimated runtime allocation: about " + neededGB + " GB. Continue?"
        root._vramWarningAction = function() {
            if (type === "start" && root.onStart) root.onStart(root.adapter)
            else if (type === "load" && root.onLoadModel && model) root.onLoadModel(root.adapter, model.id)
        }
        root._showVramWarning = true
    }
}
