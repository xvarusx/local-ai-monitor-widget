import QtQuick
import QtQuick.Controls 2.15

// ConfirmButton: two-click confirmation for VRAM warnings
// Receives theme as property

Item {
    id: root
    property string warningText: "Warning"
    property string confirmText: "Confirm"
    property var onConfirm: null
    // Uses inherited visible property from Item

    // Injected theme (required)
    property var theme

    // Resolved theme values with fallbacks
    readonly property color t_urgent: theme ? theme.urgent : "#f7768e"
    readonly property color t_foreground: theme ? theme.foreground : "#cacccc"
    readonly property color t_background: theme ? theme.background : "#1a1b26"
    readonly property string t_fontFamily: theme ? theme.fontFamily : "monospace"
    readonly property int t_fontSizeBody: theme ? theme.fontSizeBody : 12
    readonly property int t_fontSizeBodySmall: theme ? theme.fontSizeBodySmall : 11
    readonly property int t_radius: theme ? theme.radius : 8
    readonly property color t_normalFill: theme ? theme.normalFill : "#1a1b26"
    readonly property color t_hoverFill: theme ? theme.hoverFill : "#24283b"
    readonly property color t_focusFill: theme ? theme.focusFill : "#24283b"
    readonly property color t_normalBorder: theme ? theme.normalBorder : "#7aa2f7"
    readonly property color t_hoverBorder: theme ? theme.hoverBorder : "#7aa2f7"
    readonly property color t_selectedBorder: theme ? theme.selectedBorder : "#7aa2f7"

    property bool _firstClick: false
    property int _autoDismissMs: 10000

    width: 360
    height: 80

    Rectangle {
        anchors.fill: parent
        color: t_background
        border.color: t_urgent
        border.width: 2
        radius: t_radius

        Column {
            anchors.centerIn: parent
            spacing: 8

            Text {
                text: root._firstClick ? root.confirmText : root.warningText
                color: root._firstClick ? t_urgent : t_foreground
                font.family: t_fontFamily
                font.pixelSize: t_fontSizeBody
                wrapMode: Text.WordWrap
                width: parent.width - 32
                horizontalAlignment: Text.AlignHCenter
            }

            Row {
                spacing: 12
                Button {
                    text: root._firstClick ? "Cancel" : "OK"
                    onClicked: {
                        if (root._firstClick) {
                            root.cancel()
                        } else {
                            root._firstClick = true
                        }
                    }
                    background: Rectangle {
                        color: hovered ? t_hoverFill : t_normalFill
                        border.color: hovered ? t_hoverBorder : t_normalBorder
                        border.width: 1
                        radius: t_radius
                    }
                    contentItem: Text {
                        text: root._firstClick ? "Cancel" : "OK"
                        color: t_foreground
                        font.family: t_fontFamily
                        font.pixelSize: t_fontSizeBodySmall
                    }
                }
                Button {
                    visible: root._firstClick
                    text: "Confirm"
                    onClicked: root.confirm()
                    background: Rectangle {
                        color: hovered ? t_hoverFill : t_normalFill
                        border.color: t_urgent
                        border.width: 2
                        radius: t_radius
                    }
                    contentItem: Text {
                        text: "Confirm"
                        color: t_urgent
                        font.family: t_fontFamily
                        font.pixelSize: t_fontSizeBodySmall
                        font.weight: Font.Bold
                    }
                }
            }
        }
    }

    Timer {
        interval: root._autoDismissMs
        running: root.visible && !root._firstClick
        repeat: false
        onTriggered: root.cancel()
    }

    function cancel() {
        root._firstClick = false
        root.visible = false
    }

    function confirm() {
        if (root.onConfirm) {
            var result = root.onConfirm()
            if (result && typeof result.then === "function") {
                result.then(root.cancel).catch(root.cancel)
            } else {
                root.cancel()
            }
        } else {
            root.cancel()
        }
    }
}