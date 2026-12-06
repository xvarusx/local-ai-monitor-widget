import QtQuick
import QtQuick.Controls 2.15

// ActionButton: button with busy state and success/error feedback
// Receives theme as property

Item {
    id: root
    property string text: "Action"
    property bool busy: false
    property string successText: "Done"
    property string errorText: "Failed"
    property int feedbackDuration: 2000
    property var onAction: null

    // Injected theme (required)
    property var theme

    // Resolved theme values with fallbacks
    readonly property color t_accent: theme ? theme.accent : "#7aa2f7"
    readonly property color t_urgent: theme ? theme.urgent : "#f7768e"
    readonly property color t_foreground: theme ? theme.foreground : "#cacccc"
    readonly property color t_muted: theme ? theme.muted : "#414868"
    readonly property string t_fontFamily: theme ? theme.fontFamily : "monospace"
    readonly property int t_fontSizeBodySmall: theme ? theme.fontSizeBodySmall : 11
    readonly property int t_radius: theme ? theme.radius : 8
    readonly property color t_normalFill: theme ? theme.normalFill : "#1a1b26"
    readonly property color t_hoverFill: theme ? theme.hoverFill : "#24283b"
    readonly property color t_focusFill: theme ? theme.focusFill : "#24283b"
    readonly property color t_normalBorder: theme ? theme.normalBorder : "#7aa2f7"
    readonly property color t_hoverBorder: theme ? theme.hoverBorder : "#7aa2f7"
    readonly property color t_selectedBorder: theme ? theme.selectedBorder : "#7aa2f7"

    property var _feedbackState: null
    property var _feedbackTimer: null

    width: 80
    height: 28

    Button {
        id: btn
        anchors.fill: parent
        enabled: !root.busy && root._feedbackState === null

        contentItem: Text {
            text: root._feedbackState === "success" ? root.successText :
                  root._feedbackState === "error" ? root.errorText : root.text
            color: root._feedbackState === "success" ? t_accent :
                   root._feedbackState === "error" ? t_urgent :
                   (btn.enabled ? t_foreground : t_muted)
            font.family: t_fontFamily
            font.pixelSize: t_fontSizeBodySmall
            font.weight: Font.Medium
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }

        background: Rectangle {
            color: btn.hovered ? t_hoverFill : t_normalFill
            border.color: btn.focus ? t_selectedBorder : (btn.hovered ? t_hoverBorder : t_normalBorder)
            border.width: (btn.focus || btn.hovered) ? 2 : 1
            radius: t_radius
        }

        onClicked: {
            if (root.busy || root._feedbackState) return
            root.busy = true
            if (root.onAction) {
                var result = root.onAction()
                if (result && typeof result.then === "function") {
                    result.then(function() {
                        root.showFeedback("success")
                    }).catch(function(err) {
                        root.showFeedback("error", err.message)
                    })
                } else {
                    root.showFeedback("success")
                }
            }
        }
    }

    function showFeedback(type, errorMsg) {
        root._feedbackState = type
        root.busy = false
        if (type === "error" && errorMsg) {
            console.warn("ActionButton error:", errorMsg)
        }
        root._feedbackTimer = Qt.callLater(function() {
            root._feedbackState = null
        }, root.feedbackDuration)
    }

    Component.onDestruction: {
        if (root._feedbackTimer) root._feedbackTimer = null
    }
}