import QtQuick

// Toast: transient notification messages
// Receives theme as property

Item {
    id: root
    property string message: ""
    property string type: "info"
    property int duration: 3000
    // Uses inherited visible property from Item

    // Injected theme (required)
    property var theme

    // Resolved theme values with fallbacks
    readonly property color t_accent: theme ? theme.accent : "#7aa2f7"
    readonly property color t_urgent: theme ? theme.urgent : "#f7768e"
    readonly property color t_surface: theme ? theme.surface : "#13141c"
    readonly property color t_foreground: theme ? theme.foreground : "#cacccc"
    readonly property color t_background: theme ? theme.background : "#1a1b26"
    readonly property color t_border: theme ? theme.border : "#292e42"
    readonly property string t_fontFamily: theme ? theme.fontFamily : "monospace"
    readonly property int t_fontSizeBodySmall: theme ? theme.fontSizeBodySmall : 11
    readonly property int t_radius: theme ? theme.radius : 8

    width: 300
    height: 48

    Rectangle {
        anchors.fill: parent
        color: {
            switch (root.type) {
                case "success": return t_accent
                case "error": return t_urgent
                default: return t_surface
            }
        }
        border.color: {
            switch (root.type) {
                case "success": case "error": return "transparent"
                default: return t_border
            }
        }
        border.width: root.type === "info" ? 1 : 0
        radius: t_radius
        opacity: 0
        Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

        Text {
            anchors.centerIn: parent
            text: root.message
            color: root.type === "info" ? t_foreground : t_background
            font.family: t_fontFamily
            font.pixelSize: t_fontSizeBodySmall
            wrapMode: Text.WordWrap
            width: parent.width - 24
        }
    }

    Timer {
        interval: root.duration
        running: root.visible
        repeat: false
        onTriggered: root.hide()
    }

    function show(msg, type, duration) {
        root.message = msg
        root.type = type || "info"
        root.duration = duration || 3000
        root.visible = true
    }

    function hide() {
        root.visible = false
    }
}