import QtQuick

Item {
    id: root
    property var adapters: []
    property var gpuMemory: null
    property var theme
    property var onLoadModel: null
    property var onUnloadModel: null
    property var onDeleteModel: null
    property var onStartRuntime: null
    property var onStopRuntime: null

    readonly property color surface: theme ? theme.surface : "#13141c"
    readonly property color background: theme ? theme.background : "#1a1b26"
    readonly property color borderColor: theme ? theme.border : "#292e42"
    readonly property color foreground: theme ? theme.foreground : "#c0caf5"
    readonly property color muted: theme ? theme.muted : "#565f89"
    readonly property color accent: theme ? theme.accent : "#7aa2f7"
    readonly property string fontFamily: theme ? theme.fontFamily : "monospace"
    readonly property int titleSize: theme ? theme.fontSizeTitle : 14
    readonly property int bodySize: theme ? theme.fontSizeBody : 12
    readonly property int captionSize: theme ? theme.fontSizeCaption : 10
    readonly property int radius: theme ? theme.radius : 9

    width: parent ? parent.width : 380
    implicitHeight: 420
    height: 420
    clip: true

    function visibleAdapters() {
        if (!root.adapters) return []
        return root.adapters.filter(function(adapter) {
            return adapter && adapter.state !== "not-installed"
        })
    }

    function rowsFor(adapter) {
        var inventory = adapter && adapter.availableModels ? adapter.availableModels : []
        var loaded = adapter && adapter.loadedModels ? adapter.loadedModels : []
        return inventory.map(function(model) {
            var active = null
            for (var i = 0; i < loaded.length; i++) {
                if (String(loaded[i].id) === String(model.id)) {
                    active = loaded[i]
                    break
                }
            }
            var size = active && active.sizeBytes !== null && active.sizeBytes !== undefined
                ? Number(active.sizeBytes) : (model.sizeBytes !== null && model.sizeBytes !== undefined ? Number(model.sizeBytes) : null)
            var vram = active && active.vramUsageBytes !== null && active.vramUsageBytes !== undefined
                ? Number(active.vramUsageBytes) : null
            var gpuPercent = size > 0 && vram !== null ? Math.max(0, Math.min(100, vram / size * 100)) : null
            return {
                id: model.id,
                displayId: model.displayId || model.digest || model.id,
                name: model.name,
                sizeHuman: model.sizeHuman || "n/a",
                sizeBytes: size,
                modifiedAt: model.modifiedAt || model.modified_at || null,
                loaded: active !== null,
                vramUsageHuman: active ? (active.vramUsageHuman || "n/a") : null,
                gpuPercent: gpuPercent,
                ramPercent: gpuPercent !== null ? 100 - gpuPercent : null,
                contextLength: active ? active.contextLength : null
            }
        }).concat(loaded.filter(function(active) {
            return !inventory.some(function(model) { return String(model.id) === String(active.id) })
        }).map(function(active) {
            var size = active.sizeBytes !== null && active.sizeBytes !== undefined ? Number(active.sizeBytes) : null
            var vram = active.vramUsageBytes !== null && active.vramUsageBytes !== undefined ? Number(active.vramUsageBytes) : null
            var gpuPercent = size > 0 && vram !== null ? Math.max(0, Math.min(100, vram / size * 100)) : null
            return { id: active.id, displayId: active.displayId || active.id, name: active.name, sizeHuman: active.sizeHuman || "n/a", sizeBytes: size,
                modifiedAt: null, loaded: true, vramUsageHuman: active.vramUsageHuman || "n/a",
                gpuPercent: gpuPercent, ramPercent: gpuPercent !== null ? 100 - gpuPercent : null,
                contextLength: active.contextLength }
        }))
    }

    function formatBytes(value) {
        if (value === null || value === undefined || !isFinite(Number(value))) return "n/a"
        var size = Number(value) / 1073741824
        return size.toFixed(1) + " GB"
    }

    function shortDate(value) {
        if (!value) return "—"
        var date = new Date(value)
        return isNaN(date.getTime()) ? "—" : Qt.formatDateTime(date, "dd MMM")
    }

    Rectangle {
        anchors.fill: parent
        color: surface
        border.color: borderColor
        border.width: 1
        radius: root.radius
    }

    Flickable {
        id: dashboardScroll
        anchors.fill: parent
        anchors.margins: 12
        clip: true
        contentWidth: width
        contentHeight: contentColumn.implicitHeight
        boundsBehavior: Flickable.StopAtBounds

    Column {
        id: contentColumn
        width: dashboardScroll.width
        spacing: 12

        Row {
            width: parent.width
            spacing: 8
            Column {
                width: parent.width - statusSummary.width - 8
                spacing: 3
                Text {
                    text: "LOCAL LLM RUNNERS"
                    color: foreground
                    font.family: fontFamily
                    font.pixelSize: titleSize
                    font.weight: Font.DemiBold
                }
                Text {
                    text: "Installed runtimes · local model inventory"
                    color: muted
                    font.family: fontFamily
                    font.pixelSize: captionSize
                }
            }
            Text {
                id: statusSummary
                text: root.visibleAdapters().filter(function(a) { return a.state === "running" }).length
                    + " / " + root.visibleAdapters().length + " online"
                color: accent
                font.family: fontFamily
                font.pixelSize: captionSize
                anchors.verticalCenter: parent.verticalCenter
            }
        }

        Rectangle { width: parent.width; height: 1; color: borderColor; opacity: 0.8 }

        Repeater {
            model: root.visibleAdapters()
            delegate: Column {
                id: runtimeBlock
                required property var modelData
                width: contentColumn.width
                spacing: 7
                property var runtime: modelData

                Row {
                    width: parent.width
                    spacing: 8
                    Rectangle {
                        width: 7; height: 7; radius: 4
                        color: runtime.state === "running" ? "#9ece6a" : runtime.state === "error" ? "#f7768e" : muted
                        anchors.verticalCenter: parent.verticalCenter
                    }
                    Text {
                        text: runtime.name
                        color: foreground
                        font.family: fontFamily
                        font.pixelSize: bodySize
                        font.weight: Font.DemiBold
                        anchors.verticalCenter: parent.verticalCenter
                    }
                    Text {
                        text: runtime.state === "running" ? "ONLINE" : runtime.state === "starting" ? "STARTING" : runtime.state === "stopping" ? "STOPPING" : runtime.state === "error" ? "ERROR" : "OFFLINE"
                        color: runtime.state === "running" ? "#9ece6a" : muted
                        font.family: fontFamily
                        font.pixelSize: captionSize
                        anchors.verticalCenter: parent.verticalCenter
                    }
                    Item { width: Math.max(0, parent.width - 230); height: 1 }
                    Text {
                        text: runtime.version ? "v" + runtime.version : ""
                        color: muted
                        font.family: fontFamily
                        font.pixelSize: captionSize
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }

                Row {
                    width: parent.width
                    spacing: 4
                    Text { width: parent.width * 0.36; text: "NAME"; color: muted; font.family: fontFamily; font.pixelSize: 9; font.bold: true }
                    Text { width: parent.width * 0.20; text: "ID"; color: muted; font.family: fontFamily; font.pixelSize: 9; font.bold: true }
                    Text { width: parent.width * 0.12; text: "SIZE"; color: muted; font.family: fontFamily; font.pixelSize: 9; font.bold: true }
                    Text { width: parent.width * 0.12; text: "MODIFIED"; color: muted; font.family: fontFamily; font.pixelSize: 9; font.bold: true }
                    Text { width: parent.width * 0.16; text: "ACTIONS"; color: muted; font.family: fontFamily; font.pixelSize: 9; font.bold: true }
                }

                Repeater {
                    model: root.rowsFor(runtime)
                    delegate: Item {
                        id: modelLine
                        required property var modelData
                        width: runtimeBlock.width
                        height: 58
                        property var entry: modelData

                        Rectangle {
                            anchors.fill: parent
                            color: entry.loaded ? Qt.rgba(accent.r, accent.g, accent.b, 0.07) : background
                            radius: 5
                            border.color: entry.loaded ? accent : borderColor
                            border.width: 1
                        }
                        Column {
                            anchors.fill: parent
                            anchors.margins: 6
                            spacing: 4
                            Row {
                                width: parent.width
                                spacing: 4
                                Text {
                                    width: parent.width * 0.36
                                    text: entry.name || "Unknown model"
                                    color: foreground
                                    font.family: fontFamily
                                    font.pixelSize: captionSize
                                    font.weight: Font.DemiBold
                                    elide: Text.ElideMiddle
                                }
                                Text {
                                    width: parent.width * 0.20
                                    text: entry.displayId || entry.id || "—"
                                    color: muted
                                    font.family: fontFamily
                                    font.pixelSize: 9
                                    elide: Text.ElideMiddle
                                }
                                Text { width: parent.width * 0.12; text: entry.sizeHuman || "n/a"; color: muted; font.family: fontFamily; font.pixelSize: 9 }
                                Text { width: parent.width * 0.12; text: root.shortDate(entry.modifiedAt); color: muted; font.family: fontFamily; font.pixelSize: 9 }
                                Row {
                                    width: parent.width * 0.16
                                    spacing: 3
                                    Text {
                                        text: entry.loaded ? "■" : "▶"
                                        color: entry.loaded ? "#e0af68" : "#9ece6a"
                                        font.pixelSize: 12
                                        MouseArea {
                                            anchors.fill: parent
                                            enabled: runtime.state === "running"
                                            onClicked: {
                                                if (entry.loaded) {
                                                    if (root.onUnloadModel) root.onUnloadModel(runtime, entry.id)
                                                } else if (root.onLoadModel) root.onLoadModel(runtime, entry.id)
                                            }
                                        }
                                    }
                                    Text {
                                        text: "×"
                                        color: runtime.id === "lmstudio" ? muted : "#f7768e"
                                        font.pixelSize: 15
                                        anchors.verticalCenter: parent.verticalCenter
                                        MouseArea {
                                            anchors.fill: parent
                                            enabled: runtime.id !== "lmstudio" && runtime.state === "running"
                                            onClicked: if (runtime.id !== "lmstudio" && root.onDeleteModel) root.onDeleteModel(runtime, entry.id)
                                        }
                                    }
                                }
                            }
                            Row {
                                width: parent.width
                                spacing: 8
                                visible: entry.loaded
                                Text {
                                    text: entry.gpuPercent !== null
                                        ? Math.round(entry.gpuPercent) + "% GPU  /  " + Math.round(entry.ramPercent) + "% RAM"
                                        : "GPU / RAM split unavailable"
                                    color: muted
                                    font.family: fontFamily
                                    font.pixelSize: 9
                                }
                                Text {
                                    text: "VRAM " + (entry.vramUsageHuman || "n/a")
                                    color: muted
                                    font.family: fontFamily
                                    font.pixelSize: 9
                                }
                            }
                        }
                    }
                }

                Text {
                    visible: root.rowsFor(runtime).length === 0
                    text: runtime.state === "running" ? "No local models found" : "Runtime is offline · start it to inspect loaded models"
                    color: muted
                    font.family: fontFamily
                    font.pixelSize: captionSize
                }

                Row {
                    width: parent.width
                    spacing: 6
                    Text {
                        text: runtime.state === "running" ? "Stop runtime" : "Start runtime"
                        color: accent
                        font.family: fontFamily
                        font.pixelSize: captionSize
                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                if (runtime.state === "running") {
                                    if (root.onStopRuntime) root.onStopRuntime(runtime)
                                } else if (root.onStartRuntime) root.onStartRuntime(runtime)
                            }
                        }
                    }
                    Text {
                        visible: !!runtime.lastError
                        text: runtime.lastError
                        color: "#f7768e"
                        font.family: fontFamily
                        font.pixelSize: 9
                        elide: Text.ElideRight
                    }
                }

                Rectangle { width: parent.width; height: 1; color: borderColor; opacity: 0.55 }
            }
        }

        Text {
            visible: root.visibleAdapters().length === 0
            width: parent.width
            text: "No local LLM runtimes detected"
            color: muted
            font.family: fontFamily
            font.pixelSize: bodySize
        }

        Text {
            visible: root.gpuMemory && root.gpuMemory.totalVramBytes > 0
            text: "GPU MEMORY  " + root.formatBytes(root.gpuMemory.usedVramBytes) + " / " + root.formatBytes(root.gpuMemory.totalVramBytes)
            color: muted
            font.family: fontFamily
            font.pixelSize: captionSize
        }
    }
    }
}
