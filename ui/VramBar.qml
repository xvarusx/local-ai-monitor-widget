import QtQuick

Item {
    id: root
    property real usedVram: 0
    property real totalVram: 0
    property int temperature: -1
    property var theme

    readonly property color t_surface: theme ? theme.surface : "#13141c"
    readonly property color t_foreground: theme ? theme.foreground : "#c0caf5"
    readonly property color t_accent: theme ? theme.accent : "#7aa2f7"
    readonly property color t_warning: theme ? theme.warning : "#e0af68"
    readonly property color t_urgent: theme ? theme.urgent : "#f7768e"
    readonly property color t_border: theme ? theme.border : "#292e42"
    readonly property string t_fontFamily: theme ? theme.fontFamily : "sans-serif"
    readonly property int t_fontSize: theme ? theme.fontSizeCaption : 10
    readonly property int t_radius: theme ? theme.radius : 8

    width: parent ? parent.width : 360
    height: 42

    Rectangle {
        anchors.fill: parent
        color: t_surface
        border.color: t_border
        border.width: 1
        radius: t_radius
    }

    Column {
        anchors.fill: parent
        anchors.leftMargin: 12
        anchors.rightMargin: 12
        anchors.topMargin: 7
        anchors.bottomMargin: 7
        spacing: 5
        Row {
            width: parent.width
            Text {
                text: root.totalVram > 0 ? "GPU MEMORY" : "GPU TELEMETRY"
                color: t_foreground
                font.family: t_fontFamily
                font.pixelSize: t_fontSize
                font.weight: Font.DemiBold
            }
            Text {
                anchors.right: parent.right
                text: root.totalVram > 0 ? root.formatText : "Unavailable"
                color: root.totalVram > 0 ? t_foreground : t_warning
                font.family: t_fontFamily
                font.pixelSize: t_fontSize
            }
        }
        Rectangle {
            width: parent.width
            height: 5
            radius: 3
            color: t_border
            visible: root.totalVram > 0
            Rectangle {
                width: parent.width * Math.max(0, Math.min(1, root.usedVram / root.totalVram))
                height: parent.height
                radius: 3
                color: root.usageColor
                Behavior on width { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }
            }
        }
    }

    readonly property real usagePercent: root.totalVram > 0 ? (root.usedVram / root.totalVram) * 100 : 0
    readonly property color usageColor: usagePercent < 60 ? t_accent : usagePercent < 85 ? t_warning : t_urgent
    readonly property string formatText: {
        var used = (root.usedVram / 1073741824).toFixed(1)
        var total = (root.totalVram / 1073741824).toFixed(1)
        return used + " / " + total + " GB · " + root.usagePercent.toFixed(0) + "%"
            + (root.temperature >= 0 ? " · " + root.temperature + "°C" : "")
    }
}
