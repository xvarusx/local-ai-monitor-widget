import QtQuick
import QtQuick.Controls 2.15

// RuntimeSection: one section per runtime in the panel
// Receives all dependencies as properties

Item {
    id: root
    property var adapter: null
    property var gpuMemory: null
    property var config: null
    property var onStart: null
    property var onStop: null
    property var onLoadModel: null
    property var onUnloadModel: null

    // Injected theme (required)
    property var theme

    // Resolved theme values with fallbacks
    readonly property color t_surface: theme ? theme.surface : "#13141c"
    readonly property color t_border: theme ? theme.border : "#292e42"
    readonly property color t_muted: theme ? theme.muted : "#414868"
    readonly property color t_foreground: theme ? theme.foreground : "#cacccc"
    readonly property string t_fontFamily: theme ? theme.fontFamily : "monospace"
    readonly property int t_fontSizeCaption: theme ? theme.fontSizeCaption : 10
    readonly property int t_fontSizeBody: theme ? theme.fontSizeBody : 12
    readonly property int t_fontSizeTitle: theme ? theme.fontSizeTitle : 14
    readonly property int t_spacingSm: theme ? theme.spacingSm : 4
    readonly property int t_spacingMd: theme ? theme.spacingMd : 6
    readonly property int t_panelPadding: theme ? theme.panelPadding : 18
    readonly property int t_cornerRadius: theme ? theme.cornerRadius : 8
    readonly property int t_controlHeight: theme ? theme.controlHeight : 28

    // VRAM warning state
    property var _vramWarningAction: null
    property var _vramWarningModel: null
    property bool _showVramWarning: false

    width: 360

    Column {
        anchors.fill: parent
        spacing: t_spacingMd

        // Header: name, status, version, endpoint
        Rectangle {
            width: parent.width
            height: 48
            color: t_surface
            border.color: t_border
            border.width: 1
            radius: t_cornerRadius

            Row {
                anchors.fill: parent
                anchors.margins: t_panelPadding
                spacing: 12

                Text {
                    text: root.adapter?.name || "Runtime"
                    color: t_foreground
                    font.family: t_fontFamily
                    font.pixelSize: t_fontSizeTitle
                    font.weight: Font.Bold
                }

                Item { width: 10 }

                StatusDot {
                    state: root.adapter?.state || "not-installed"
                    label: ""
                    lastError: root.adapter?.lastError
                    theme: theme
                }

                Item { width: 10 }

                Text {
                    text: root.adapter?.version ? "v" + root.adapter.version : ""
                    color: t_muted
                    font.family: t_fontFamily
                    font.pixelSize: t_fontSizeCaption
                }

                Text {
                    text: root.adapter?.endpoint || ""
                    color: t_muted
                    font.family: t_fontFamily
                    font.pixelSize: t_fontSizeCaption
                }
            }
        }

        // Action buttons (Start/Stop)
        Row {
            spacing: t_spacingSm
            ActionButton {
                text: root.adapter?.state === "running" ? "Stop" : "Start"
                busy: root.adapter?.busy || false
                visible: root.adapter?.state !== "not-installed" && root.adapter?.state !== "error"
                theme: theme
                onAction: {
                    if (root.adapter?.state === "running") {
                        if (root.onStop) return root.onStop(root.adapter)
                    } else {
                        if (root.checkVramForStart()) return
                        if (root.onStart) return root.onStart(root.adapter)
                    }
                }
            }
        }

        // Loaded models
        Column {
            spacing: 4
            visible: root.adapter?.loadedModels && root.adapter.loadedModels.length > 0

            Text {
                text: "Loaded Models"
                color: t_muted
                font.family: t_fontFamily
                font.pixelSize: t_fontSizeCaption
                font.weight: Font.Bold
            }

            Repeater {
                model: root.adapter?.loadedModels || []
                delegate: ModelRow {
                    model: modelData
                    isLoaded: true
                    theme: theme
                    onAction: {
                        if (action === "unload" && root.onUnloadModel) {
                            root.onUnloadModel(root.adapter, modelData.id)
                        }
                    }
                }
            }
        }

        // Empty state for loaded models
        EmptyState {
            type: "no-models-loaded"
            theme: theme
            visible: !root.adapter?.loadedModels || root.adapter.loadedModels.length === 0
        }

        // Available models (expandable)
        Column {
            id: availableColumn
            spacing: 4
            property bool expanded: false

            Row {
                spacing: 8
                Text {
                    text: "Available Models"
                    color: t_muted
                    font.family: t_fontFamily
                    font.pixelSize: t_fontSizeCaption
                    font.weight: Font.Bold
                }
                // Expand/collapse indicator using Text with Unicode
                Text {
                    id: expandIcon
                    text: availableColumn.expanded ? "▲" : "▼"
                    color: t_muted
                    font.family: t_fontFamily
                    font.pixelSize: 10
                    width: 16
                    height: 16
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    Behavior on rotation { NumberAnimation { duration: 150 } }
                    rotation: availableColumn.expanded ? 180 : 0
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: availableColumn.expanded = !availableColumn.expanded
                }
            }

            Loader {
                active: parent.expanded
                sourceComponent: availableModelsList
            }
        }

        Component {
            id: availableModelsList
            Column {
                spacing: 4
                visible: root.adapter?.availableModels && root.adapter.availableModels.length > 0

                Repeater {
                    model: root.adapter?.availableModels || []
                    delegate: ModelRow {
                        model: modelData
                        isLoaded: false
                        showAction: root.adapter?.id !== "vllm"
                        actionText: "Load"
                        theme: theme
                        onAction: {
                            if (action === "load" && root.onLoadModel) {
                                if (root.checkVramForLoad(modelData)) return
                                root.onLoadModel(root.adapter, modelData.id)
                            }
                        }
                    }
                }
            }
        }

        // Empty state for available models
        EmptyState {
            type: "no-models-downloaded"
            theme: theme
            visible: (!root.adapter?.availableModels || root.adapter.availableModels.length === 0) && (root.adapter?.id !== "vllm" || (root.adapter?.availableModels && root.adapter.availableModels.length === 0))
        }
    }

    // VRAM Warning ConfirmButton
    ConfirmButton {
        id: vramConfirmButton
        visible: root._showVramWarning
        warningText: root._vramWarningText
        confirmText: "Confirm"
        theme: theme
        onConfirm: {
            if (root._vramWarningAction) {
                var action = root._vramWarningAction
                root._vramWarningAction = null
                root._vramWarningModel = null
                root._showVramWarning = false
                action()
            }
        }
    }

    // Estimate VRAM needed for starting a runtime
    function estimateRuntimeVram() {
        switch (root.adapter?.id) {
            case "ollama": return 1.5 * 1024 * 1024 * 1024
            case "lmstudio": return 1.0 * 1024 * 1024 * 1024
            case "vllm": return 2.0 * 1024 * 1024 * 1024
            default: return 1.5 * 1024 * 1024 * 1024
        }
    }

    // Check VRAM before starting runtime
    function checkVramForStart() {
        if (!root.gpuMemory || !root.config) return false
        var freeVram = root.gpuMemory.freeVramBytes
        var threshold = root.config.config.ui.vram_warning_threshold_percent || 80
        var maxAllowed = freeVram * threshold / 100
        var estimated = root.estimateRuntimeVram()

        if (estimated > maxAllowed) {
            root.showVramWarning(estimated, "start")
            return true
        }
        return false
    }

    // Check VRAM before loading model
    function checkVramForLoad(model) {
        if (!root.gpuMemory || !root.config) return false
        var freeVram = root.gpuMemory.freeVramBytes
        var threshold = root.config.config.ui.vram_warning_threshold_percent || 80
        var maxAllowed = freeVram * threshold / 100
        var estimated = model.sizeBytes || root.estimateRuntimeVram()

        if (estimated > maxAllowed) {
            root.showVramWarning(estimated, "load", model)
            return true
        }
        return false
    }

    function showVramWarning(estimatedBytes, actionType, model) {
        var usedGB = (root.gpuMemory.usedVramBytes / (1024*1024*1024)).toFixed(1)
        var totalGB = (root.gpuMemory.totalVramBytes / (1024*1024*1024)).toFixed(1)
        var neededGB = (estimatedBytes / (1024*1024*1024)).toFixed(1)
        var freeGB = (root.gpuMemory.freeVramBytes / (1024*1024*1024)).toFixed(1)

        var actionText = actionType === "start" ? "start " + root.adapter.name : "load " + (model?.name || "model")
        root._vramWarningText = "This will likely exceed available VRAM (" + usedGB + " / " + totalGB + " GB used, ~" + neededGB + " GB needed for " + actionText + ")"

        root._vramWarningAction = function() {
            if (actionType === "start") {
                if (root.onStart) root.onStart(root.adapter)
            } else {
                if (root.onLoadModel) root.onLoadModel(root.adapter, model.id)
            }
        }
        root._vramWarningModel = model
        root._showVramWarning = true
    }
}