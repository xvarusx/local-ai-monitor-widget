import QtQuick

Item {
    id: root
    property var adapters: []
    property var gpuMemory: null
    property var theme
    property var onLoadModel: null
    property var onUnloadModel: null
    property var onDeleteModel: null
    property string selectedRuntimeId: ""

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
            return adapter && adapter.installed && adapter.state !== "not-installed"
        })
    }

    function currentAdapter() {
        var list = root.visibleAdapters()
        if (list.length === 0) return null
        for (var i = 0; i < list.length; i++)
            if (list[i].id === root.selectedRuntimeId) return list[i]
        return list[0]
    }

    function selectRuntime(adapter) {
        if (adapter) root.selectedRuntimeId = adapter.id
    }

    function rowsFor(adapter) {
        if (!adapter) return []
        var inventory = adapter.availableModels || []
        var loaded = adapter.loadedModels || []
        return inventory.map(function(model) {
            var active = null
            for (var i = 0; i < loaded.length; i++) {
                if (String(loaded[i].id) === String(model.id)) { active = loaded[i]; break }
            }
            var size = active && active.sizeBytes !== null && active.sizeBytes !== undefined
                ? Number(active.sizeBytes) : (model.sizeBytes !== null && model.sizeBytes !== undefined ? Number(model.sizeBytes) : null)
            var vram = active && active.vramUsageBytes !== null && active.vramUsageBytes !== undefined
                ? Number(active.vramUsageBytes) : null
            var gpuPercent = size > 0 && vram !== null ? Math.max(0, Math.min(100, vram / size * 100)) : null
            return {
                id: model.id, displayId: model.displayId || model.digest || model.id,
                name: model.name, sizeHuman: model.sizeHuman || "n/a",
                modifiedAt: model.modifiedAt || model.modified_at || null,
                loaded: active !== null,
                vramUsageHuman: active ? (active.vramUsageHuman || "n/a") : null,
                gpuPercent: gpuPercent, ramPercent: gpuPercent !== null ? 100 - gpuPercent : null
            }
        }).concat(loaded.filter(function(active) {
            return !inventory.some(function(model) { return String(model.id) === String(active.id) })
        }).map(function(active) {
            var size = active.sizeBytes !== null && active.sizeBytes !== undefined ? Number(active.sizeBytes) : null
            var vram = active.vramUsageBytes !== null && active.vramUsageBytes !== undefined ? Number(active.vramUsageBytes) : null
            var gpuPercent = size > 0 && vram !== null ? Math.max(0, Math.min(100, vram / size * 100)) : null
            return { id: active.id, displayId: active.displayId || active.id, name: active.name,
                sizeHuman: active.sizeHuman || "n/a", modifiedAt: null, loaded: true,
                vramUsageHuman: active.vramUsageHuman || "n/a", gpuPercent: gpuPercent,
                ramPercent: gpuPercent !== null ? 100 - gpuPercent : null }
        }))
    }

    function formatBytes(value) {
        if (value === null || value === undefined || !isFinite(Number(value))) return "n/a"
        return (Number(value) / 1073741824).toFixed(1) + " GB"
    }

    function shortDate(value) {
        if (!value) return "—"
        var date = new Date(value)
        return isNaN(date.getTime()) ? String(value) : Qt.formatDateTime(date, "dd MMM")
    }

    Rectangle {
        anchors.fill: parent
        color: root.surface
        border.color: root.borderColor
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
            spacing: 10

            Row {
                width: parent.width
                spacing: 8
                Column {
                    width: parent.width - statusSummary.width - 8
                    spacing: 3
                    Text {
                        text: "LOCAL LLM RUNNERS"
                        color: root.foreground
                        font.family: root.fontFamily
                        font.pixelSize: root.titleSize
                        font.weight: Font.DemiBold
                    }
                    Text {
                        text: "Installed runtimes · local model inventory"
                        color: root.muted
                        font.family: root.fontFamily
                        font.pixelSize: root.captionSize
                    }
                }
                Text {
                    id: statusSummary
                    text: root.visibleAdapters().filter(function(a) { return a.state === "running" }).length
                        + " / " + root.visibleAdapters().length + " online"
                    color: root.accent
                    font.family: root.fontFamily
                    font.pixelSize: root.captionSize
                    anchors.verticalCenter: parent.verticalCenter
                }
            }

            // Runner tabs: green means API is reachable; red means installed but offline/error.
            Row {
                width: parent.width
                spacing: 6
                Repeater {
                    model: root.visibleAdapters()
                    delegate: Rectangle {
                        required property var modelData
                        property var runtime: modelData
                        width: Math.max(84, (contentColumn.width - (root.visibleAdapters().length - 1) * 6) / Math.max(1, root.visibleAdapters().length))
                        height: 34
                        radius: 6
                        color: root.currentAdapter() && root.currentAdapter().id === runtime.id
                            ? Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.16) : root.background
                        border.width: root.currentAdapter() && root.currentAdapter().id === runtime.id ? 1 : 0
                        border.color: root.accent

                        Row {
                            anchors.centerIn: parent
                            spacing: 6
                            Rectangle {
                                width: 7; height: 7; radius: 4
                                anchors.verticalCenter: parent.verticalCenter
                                color: runtime.state === "running" ? "#9ece6a" : "#f7768e"
                            }
                            Text {
                                text: runtime.name
                                color: root.foreground
                                font.family: root.fontFamily
                                font.pixelSize: root.captionSize
                                font.weight: Font.DemiBold
                                anchors.verticalCenter: parent.verticalCenter
                            }
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: root.selectRuntime(runtime)
                        }
                    }
                }
            }

            Rectangle { width: parent.width; height: 1; color: root.borderColor; opacity: 0.8 }

            // Only the selected runner's inventory is shown.
            Column {
                id: selectedSection
                width: parent.width
                spacing: 8
                property var runtime: root.currentAdapter()

                Row {
                    width: parent.width
                    spacing: 6
                    Rectangle {
                        width: 7; height: 7; radius: 4
                        anchors.verticalCenter: parent.verticalCenter
                        color: selectedSection.runtime && selectedSection.runtime.state === "running" ? "#9ece6a" : "#f7768e"
                    }
                    Text {
                        text: selectedSection.runtime ? selectedSection.runtime.name : "No runtime detected"
                        color: root.foreground
                        font.family: root.fontFamily
                        font.pixelSize: root.bodySize
                        font.weight: Font.DemiBold
                    }
                    Text {
                        text: selectedSection.runtime
                            ? (selectedSection.runtime.state === "running" ? "ACTIVE" : "OFFLINE")
                            : ""
                        color: selectedSection.runtime && selectedSection.runtime.state === "running" ? "#9ece6a" : "#f7768e"
                        font.family: root.fontFamily
                        font.pixelSize: root.captionSize
                    }
                }

                Row {
                    width: parent.width
                    spacing: 4
                    Text { width: parent.width * 0.35; text: "NAME"; color: root.muted; font.family: root.fontFamily; font.pixelSize: 9; font.bold: true }
                    Text { width: parent.width * 0.19; text: "ID"; color: root.muted; font.family: root.fontFamily; font.pixelSize: 9; font.bold: true }
                    Text { width: parent.width * 0.12; text: "SIZE"; color: root.muted; font.family: root.fontFamily; font.pixelSize: 9; font.bold: true }
                    Text { width: parent.width * 0.15; text: "MODIFIED"; color: root.muted; font.family: root.fontFamily; font.pixelSize: 9; font.bold: true }
                    Text { width: parent.width * 0.16; text: "ACTIONS"; color: root.muted; font.family: root.fontFamily; font.pixelSize: 9; font.bold: true }
                }

                Repeater {
                    model: selectedSection.runtime ? root.rowsFor(selectedSection.runtime) : []
                    delegate: Item {
                        required property var modelData
                        property var entry: modelData
                        width: selectedSection.width
                        height: entry.loaded ? 54 : 38

                        Rectangle {
                            anchors.fill: parent
                            radius: 5
                            color: entry.loaded ? Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.07) : root.background
                            border.color: entry.loaded ? root.accent : root.borderColor
                            border.width: 1
                        }
                        Column {
                            anchors.fill: parent
                            anchors.margins: 5
                            spacing: 3
                            Row {
                                width: parent.width
                                spacing: 4
                                Text {
                                    width: parent.width * 0.35
                                    text: entry.name || "Unknown model"
                                    color: root.foreground
                                    font.family: root.fontFamily
                                    font.pixelSize: root.captionSize
                                    font.weight: Font.DemiBold
                                    elide: Text.ElideMiddle
                                }
                                Text {
                                    width: parent.width * 0.19
                                    text: entry.displayId || entry.id || "—"
                                    color: root.muted
                                    font.family: root.fontFamily
                                    font.pixelSize: 9
                                    elide: Text.ElideMiddle
                                }
                                Text { width: parent.width * 0.12; text: entry.sizeHuman || "n/a"; color: root.muted; font.family: root.fontFamily; font.pixelSize: 9 }
                                Text { width: parent.width * 0.15; text: root.shortDate(entry.modifiedAt); color: root.muted; font.family: root.fontFamily; font.pixelSize: 9 }
                                Row {
                                    width: parent.width * 0.16
                                    spacing: 8
                                    Text {
                                        text: entry.loaded ? "■" : "▶"
                                        color: entry.loaded ? "#f7768e" : "#9ece6a"
                                        font.pixelSize: 14
                                        anchors.verticalCenter: parent.verticalCenter
                                        MouseArea {
                                            anchors.fill: parent
                                            enabled: selectedSection.runtime && selectedSection.runtime.state === "running"
                                            onClicked: {
                                                if (entry.loaded) {
                                                    if (root.onUnloadModel) root.onUnloadModel(selectedSection.runtime, entry.id)
                                                } else if (root.onLoadModel) root.onLoadModel(selectedSection.runtime, entry.id)
                                            }
                                        }
                                    }
                                    Text {
                                        text: "×"
                                        color: selectedSection.runtime && selectedSection.runtime.id === "lmstudio" ? root.muted : "#f7768e"
                                        font.pixelSize: 15
                                        anchors.verticalCenter: parent.verticalCenter
                                        MouseArea {
                                            anchors.fill: parent
                                            enabled: selectedSection.runtime && selectedSection.runtime.id !== "lmstudio"
                                                && selectedSection.runtime.state === "running"
                                            onClicked: if (root.onDeleteModel) root.onDeleteModel(selectedSection.runtime, entry.id)
                                        }
                                    }
                                }
                            }
                            Row {
                                width: parent.width
                                visible: entry.loaded
                                spacing: 8
                                Text {
                                    text: entry.gpuPercent !== null
                                        ? Math.round(entry.gpuPercent) + "% GPU / " + Math.round(entry.ramPercent) + "% RAM"
                                        : "GPU / RAM split unavailable"
                                    color: root.muted
                                    font.family: root.fontFamily
                                    font.pixelSize: 9
                                }
                                Text {
                                    text: "VRAM " + (entry.vramUsageHuman || "n/a")
                                    color: root.muted
                                    font.family: root.fontFamily
                                    font.pixelSize: 9
                                }
                            }
                        }
                    }
                }

                Text {
                    visible: selectedSection.runtime && root.rowsFor(selectedSection.runtime).length === 0
                    text: selectedSection.runtime && selectedSection.runtime.state === "running"
                        ? "No models reported by this runner"
                        : "Runner is installed but offline. Open it manually to inspect and manage models."
                    color: root.muted
                    font.family: root.fontFamily
                    font.pixelSize: root.captionSize
                    wrapMode: Text.Wrap
                }

                Text {
                    visible: !!(selectedSection.runtime && selectedSection.runtime.lastError
                        && selectedSection.runtime.state === "error")
                    text: selectedSection.runtime ? selectedSection.runtime.lastError : ""
                    color: "#f7768e"
                    font.family: root.fontFamily
                    font.pixelSize: 9
                    wrapMode: Text.Wrap
                }
            }

            Rectangle { width: parent.width; height: 1; color: root.borderColor; opacity: 0.55 }

            Text {
                visible: root.gpuMemory && root.gpuMemory.totalVramBytes > 0
                text: "GPU MEMORY  " + root.formatBytes(root.gpuMemory.usedVramBytes) + " / " + root.formatBytes(root.gpuMemory.totalVramBytes)
                color: root.muted
                font.family: root.fontFamily
                font.pixelSize: root.captionSize
            }
        }
    }

    onAdaptersChanged: {
        var list = root.visibleAdapters()
        if (list.length > 0 && !list.some(function(a) { return a.id === root.selectedRuntimeId }))
            root.selectedRuntimeId = list[0].id
    }
}
