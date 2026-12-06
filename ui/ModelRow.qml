import QtQuick

Item {
    id: root
    property var model: null
    property bool isLoaded: false
    property bool showAction: true
    property string actionText: "Load"
    property var onAction: null
    property var theme

    readonly property color textColor: theme ? theme.foreground : "#c0caf5"
    readonly property color mutedColor: theme ? theme.muted : "#565f89"
    readonly property color borderColor: theme ? theme.border : "#292e42"
    readonly property string fontFamily: theme ? theme.fontFamily : "sans-serif"
    readonly property int fontSize: theme ? theme.fontSizeBody : 12
    readonly property int captionSize: theme ? theme.fontSizeCaption : 10

    width: parent ? parent.width : 360
    implicitHeight: isLoaded ? 64 : 48
    height: implicitHeight

    Rectangle {
        anchors.fill: parent
        color: theme ? theme.background : "#1a1b26"
        border.color: borderColor
        border.width: 1
        radius: theme ? theme.radiusSmall : 5
    }

    Row {
        anchors.fill: parent
        anchors.margins: 8
        spacing: 8

        Column {
            width: Math.max(0, parent.width - (root.showAction ? 84 : 0) - parent.spacing)
            anchors.verticalCenter: parent.verticalCenter
            spacing: 4

            Text {
                width: parent.width
                text: root.model && root.model.name ? root.model.name : "Unknown model"
                color: textColor
                font.family: fontFamily
                font.pixelSize: fontSize
                font.weight: Font.DemiBold
                elide: Text.ElideMiddle
            }

            Row {
                width: parent.width
                spacing: 8
                Text {
                    text: root.model && root.model.sizeHuman ? root.model.sizeHuman : "Size unavailable"
                    color: mutedColor
                    font.family: fontFamily
                    font.pixelSize: captionSize
                }
                Text {
                    visible: !!(root.model && root.model.quantization)
                    text: root.model && root.model.quantization ? root.model.quantization : ""
                    color: mutedColor
                    font.family: fontFamily
                    font.pixelSize: captionSize
                }
                Text {
                    visible: !!(root.model && root.model.parameterCount)
                    text: root.model && root.model.parameterCount ? root.model.parameterCount : ""
                    color: mutedColor
                    font.family: fontFamily
                    font.pixelSize: captionSize
                }
            }

            Text {
                visible: root.isLoaded
                width: parent.width
                text: {
                    if (!root.model) return ""
                    var details = []
                    details.push("VRAM " + (root.model.vramUsageHuman || "n/a"))
                    if (root.model.contextLength) details.push("Context " + Number(root.model.contextLength).toLocaleString())
                    if (root.model.autoUnloadAt) details.push("Expires " + Qt.formatDateTime(new Date(root.model.autoUnloadAt), "HH:mm"))
                    return details.join("  ·  ")
                }
                color: mutedColor
                font.family: fontFamily
                font.pixelSize: captionSize
                elide: Text.ElideRight
            }
        }

        ActionButton {
            visible: root.showAction
            width: 76
            height: 28
            anchors.verticalCenter: parent.verticalCenter
            text: root.isLoaded ? "Unload" : root.actionText
            busy: root.model ? (root.model.loading || root.model.unloading || false) : false
            theme: root.theme
            onAction: function() {
                if (root.onAction && root.model) return root.onAction(root.model.id, root.isLoaded ? "unload" : "load")
            }
        }
    }
}
