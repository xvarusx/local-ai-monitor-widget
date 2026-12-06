import Quickshell
import Quickshell.Io
import QtQuick

// Settings: loads settings.json next to shell.qml, with defaults and validation

Item {
    id: root
    visible: false
    width: 0
    height: 0

    readonly property string settingsPath: Quickshell.shellDir + "/settings.json"

    FileView {
        id: settingsFile
        path: root.settingsPath
        watchChanges: true
        preload: true

        JsonAdapter {
            id: data

            property string screenName: ""
            property string corner: "top-right"
            property int offsetX: 30
            property int offsetY: 550  // Below hw-card (75 + 450 + 25 gap)
            property int width: 400
            property int height: 500
        }

        onAdapterUpdated: writeAdapter()
        onLoaded: {
            console.log("ai-card: settings loaded from", root.settingsPath)
            for (let i = 0; i < Quickshell.screens.length; i++)
                console.log("ai-card: available monitor:", Quickshell.screens[i].name)
        }
        onLoadFailed: {
            console.warn("ai-card: settings could not be loaded; writing defaults:", error)
            writeAdapter()
        }
        onFileChanged: reload()
        onSaveFailed: error => console.warn("ai-card: could not save settings:", error)
    }

    readonly property var selectedScreen: {
        const screens = Quickshell.screens
        if (!screens || screens.length === 0)
            return null

        for (let i = 0; i < screens.length; i++) {
            if (data.screenName !== "" && screens[i].name === data.screenName)
                return screens[i]
        }
        return screens[0]
    }

    readonly property string screenName: data.screenName
    readonly property string corner: data.corner
    readonly property int offsetX: data.offsetX
    readonly property int offsetY: data.offsetY
    readonly property int widgetWidth: data.width
    readonly property int widgetHeight: data.height
}