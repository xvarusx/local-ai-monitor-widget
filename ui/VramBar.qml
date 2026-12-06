import QtQuick

// VramBar: GPU memory bar at top of panel
// Receives theme as property

Item {
    id: root
    property int usedVram: 0
    property int totalVram: 0
    property int temperature: 0

    // Injected theme (required)
    property var theme

    // Resolved theme values with fallbacks
    readonly property color t_surface: theme ? theme.surface : "#13141c"
    readonly property color t_foreground: theme ? theme.foreground : "#cacccc"
    readonly property color t_accent: theme ? theme.accent : "#7aa2f7"
    readonly property color t_urgent: theme ? theme.urgent : "#f7768e"
    readonly property color t_border: theme ? theme.border : "#292e42"
    readonly property string t_fontFamily: theme ? theme.fontFamily : "monospace"
    readonly property int t_fontSizeBodySmall: theme ? theme.fontSizeBodySmall : 11
    readonly property int t_radius: theme ? theme.radius : 8

    width: 360
    height: 32

    Rectangle {
        anchors.fill: parent
        color: t_surface
        border.color: t_border
        border.width: 1
        radius: t_radius

        // Progress bar background
        Rectangle {
            x: 12
            y: 8
            width: parent.width - 24
            height: 8
            color: t_surface
            radius: 4

            // Progress fill
            Rectangle {
                width: (root.totalVram > 0) ? (parent.width * root.usedVram / root.totalVram) : 0
                height: parent.height
                color: root.usageColor
                radius: 4
                Behavior on width { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
            }
        }

        // Text overlay
        Row {
            anchors.centerIn: parent
            spacing: 16

            Text {
                text: root.formatText
                color: t_foreground
                font.family: t_fontFamily
                font.pixelSize: t_fontSizeBodySmall
                font.weight: Font.Medium
            }

            Text {
                text: root.temperature + "°C"
                color: root.tempColor
                font.family: t_fontFamily
                font.pixelSize: t_fontSizeBodySmall
            }
        }
    }

    readonly property real usagePercent: root.totalVram > 0 ? (root.usedVram / root.totalVram) * 100 : 0

    readonly property color usageColor: {
        if (root.usagePercent < 50) return t_accent
        else if (root.usagePercent < 80) return t_urgent
        else return t_urgent
    }

    readonly property color tempColor: {
        if (root.temperature < 60) return t_accent
        else if (root.temperature < 75) return t_urgent
        else return t_urgent
    }

    readonly property string formatText: {
        var usedGB = (root.usedVram / (1024*1024*1024)).toFixed(1)
        var totalGB = (root.totalVram / (1024*1024*1024)).toFixed(1)
        return usedGB + " / " + totalGB + " GB (" + root.usagePercent.toFixed(0) + "%)"
    }
}