import QtQuick

// StatusDot: colored dot + label for runtime status
// Receives theme as property, handles undefined gracefully

Item {
    id: root
    property string state: "not-installed"
    property string label: ""
    property bool showTooltip: true
    property string lastError: ""

    // Injected theme (required)
    property var theme

    // Resolved theme values with fallbacks
    readonly property color t_accent: theme ? theme.accent : "#7aa2f7"
    readonly property color t_urgent: theme ? theme.urgent : "#f7768e"
    readonly property color t_muted: theme ? theme.muted : "#414868"
    readonly property string t_fontFamily: theme ? theme.fontFamily : "monospace"
    readonly property int t_fontSizeBodySmall: theme ? theme.fontSizeBodySmall : 11

    readonly property color stateColor: {
        switch (root.state) {
            case "running": return t_accent
            case "starting": case "stopping": return t_urgent
            case "error": return t_urgent
            case "not-installed": case "stopped": return t_muted
            default: return t_muted
        }
    }

    readonly property string stateText: {
        switch (root.state) {
            case "running": return "Running"
            case "starting": return "Starting…"
            case "stopping": return "Stopping…"
            case "error": return "Error"
            case "not-installed": return "Not installed"
            case "stopped": return "Stopped"
            default: return "Unknown"
        }
    }

    width: 120
    height: 24

    Row {
        anchors.centerIn: parent
        spacing: 6

        Rectangle {
            width: 10
            height: 10
            radius: 5
            color: root.stateColor
            Behavior on color { ColorAnimation { duration: 200 } }
        }

        Text {
            id: stateText
            text: root.label || root.stateText
            color: root.stateColor
            font.family: t_fontFamily
            font.pixelSize: t_fontSizeBodySmall
            font.weight: Font.Medium
        }
    }
}