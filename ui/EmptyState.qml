import QtQuick

// EmptyState: reusable empty state messages
// Receives theme as property

Item {
    id: root
    property string type: "not-installed"
    property string customMessage: ""

    // Injected theme (required)
    property var theme

    // Resolved theme values with fallbacks
    readonly property color t_muted: theme ? theme.muted : "#414868"
    readonly property string t_fontFamily: theme ? theme.fontFamily : "monospace"
    readonly property int t_fontSizeCaption: theme ? theme.fontSizeCaption : 10

    width: 360
    height: 60

    Column {
        anchors.centerIn: parent
        spacing: 4

        Text {
            text: root.displayText
            color: t_muted
            font.family: t_fontFamily
            font.pixelSize: t_fontSizeCaption
            horizontalAlignment: Text.AlignHCenter
        }

        Text {
            visible: root.type === "not-installed"
            text: "Install " + (root.customMessage || "the runtime") + " to use it"
            color: t_muted
            font.family: t_fontFamily
            font.pixelSize: t_fontSizeCaption
            horizontalAlignment: Text.AlignHCenter
        }
    }

    readonly property string displayText: {
        switch (root.type) {
            case "not-installed": return "Not installed"
            case "no-models-loaded": return "No models loaded"
            case "no-models-downloaded": return "No models downloaded"
            default: return root.customMessage || "Empty"
        }
    }
}