import QtQuick

// ModelRow: row for loaded or available model
// Receives theme as property, handles undefined gracefully

Item {
    id: root
    property var model: null
    property bool isLoaded: false
    property bool showAction: true
    property string actionText: "Load"
    property var onAction: null

    // Injected theme (required)
    property var theme

    readonly property color textColor: theme ? theme.foreground : "#cacccc"
    readonly property color mutedColor: theme ? theme.muted : "#414868"
    readonly property string fontFamily: theme ? theme.fontFamily : "monospace"
    readonly property int fontSize: theme ? theme.fontSizeBodySmall : 11
    readonly property int monoSize: theme ? theme.fontSizeBodySmall : 11

    width: 360
    height: isLoaded ? 56 : 40

    Column {
        anchors.fill: parent
        spacing: 2

        Row {
            spacing: 8

            Text {
                text: root.model?.name || "Unknown"
                color: root.textColor
                font.family: root.fontFamily
                font.pixelSize: root.fontSize
                elide: Text.ElideRight
                width: 200
            }

            Text {
                text: root.model?.sizeHuman || "unknown"
                color: root.mutedColor
                font.family: root.fontFamily
                font.pixelSize: root.monoSize
            }

            Text {
                text: root.model?.quantization || ""
                color: root.mutedColor
                font.family: root.fontFamily
                font.pixelSize: root.monoSize
            }

            Text {
                text: root.model?.parameterCount || ""
                color: root.mutedColor
                font.family: root.fontFamily
                font.pixelSize: root.monoSize
            }
        }

        Loader {
            active: root.isLoaded
            sourceComponent: loadedDetails
        }
    }

    Component {
        id: loadedDetails
        Column {
            spacing: 2
            Row {
                spacing: 16
                Text {
                    text: "VRAM: " + (root.model?.vramUsageHuman || "unknown")
                    color: root.mutedColor
                    font.family: root.fontFamily
                    font.pixelSize: root.monoSize
                }
                Text {
                    text: "Context: " + (root.model?.contextLength ? (root.model.contextLength / 1024).toFixed(0) + "k" : "unknown")
                    color: root.mutedColor
                    font.family: root.fontFamily
                    font.pixelSize: root.monoSize
                }
                Text {
                    text: "Auto-unload: " + (root.model?.autoUnloadAt ? Qt.formatDateTime(new Date(root.model.autoUnloadAt), "HH:mm:ss") : "never")
                    color: root.mutedColor
                    font.family: root.fontFamily
                    font.pixelSize: root.monoSize
                }
            }
            ActionButton {
                text: "Unload"
                busy: root.model?.unloading || false
                theme: theme
                onAction: function() {
                    if (root.onAction) return root.onAction(root.model.id, "unload")
                }
            }
        }
    }

    ActionButton {
        visible: !root.isLoaded && root.showAction
        text: root.actionText
        busy: root.model?.loading || false
        theme: theme
        onAction: function() {
            if (root.onAction) return root.onAction(root.model.id, "load")
        }
    }
}