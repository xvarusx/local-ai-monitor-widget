import QtQuick
import Quickshell
import Quickshell.Io

// Theme: standalone theme reader for Omarchy colors.toml and Hyprland rounding
// No dependency on Omarchy host singletons (Commons.Color/Style)
// FALLBACK palette is clearly marked and logs a warning when activated

Item {
    id: root
    visible: false
    width: 0
    height: 0

    // ---------------------------------------------------------- FALLBACK palette
    property bool fallbackActive: false

    readonly property color fallbackForeground: "#cacccc"
    readonly property color fallbackBackground: "#1a1b26"
    readonly property color fallbackSurface: "#13141c"
    readonly property color fallbackAccent: "#7aa2f7"
    readonly property color fallbackUrgent: "#f7768e"
    readonly property color fallbackMuted: "#414868"
    readonly property color fallbackBorder: "#292e42"
    readonly property color fallbackSuccess: "#9ece6a"
    readonly property color fallbackWarning: "#e0af68"
    readonly property int fallbackCornerRadius: 8

    readonly property int fallbackSpacingXs: 2
    readonly property int fallbackSpacingSm: 4
    readonly property int fallbackSpacingMd: 6
    readonly property int fallbackSpacingLg: 8
    readonly property int fallbackSpacingXl: 10

    readonly property string fallbackFontFamily: "monospace"
    readonly property int fallbackFontSizeCaption: 10
    readonly property int fallbackFontSizeBody: 12
    readonly property int fallbackFontSizeTitle: 14
    readonly property int fallbackFontSizeSubtitle: 13
    readonly property int fallbackFontSizeHeading: 16

    // ---------------------------------------------------------- Public properties (always available)
    property color foreground: "#cacccc"
    property color background: "#1a1b26"
    property color surface: "#13141c"
    property color accent: "#7aa2f7"
    property color urgent: "#f7768e"
    property color muted: "#414868"
    property color border: "#292e42"
    property color success: "#9ece6a"
    property color warning: "#e0af68"

    property int radius: 8
    property int radiusSmall: 4

    property int spacingXs: 2
    property int spacingSm: 4
    property int spacingMd: 6
    property int spacingLg: 8
    property int spacingXl: 10

    property string fontFamily: "monospace"
    property int fontSizeCaption: 10
    property int fontSizeBody: 12
    property int fontSizeTitle: 14
    property int fontSizeSubtitle: 13
    property int fontSizeHeading: 16

    property color _brightForeground: "#c0caf5"

    // Ready flag
    property bool ready: false

    // ---------------------------------------------------------- Theme file watcher
    readonly property string themePath: Quickshell.env("HOME") + "/.local/state/omarchy/current/theme/colors.toml"

    FileView {
        id: themeFile
        path: root.themePath
        watchChanges: true
        preload: true
        onLoaded: root.parseTheme(text())
        onFileChanged: root.parseTheme(text())
        onLoadFailed: {
            console.warn("Theme: could not load colors.toml:", error)
            if (root._firstLoad) root.activateFallback()
        }
    }

    // ---------------------------------------------------------- Hyprland rounding query
    Process {
        id: roundingProc
        command: ["hyprctl", "-j", "getoption", "decoration:rounding"]
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: function(text) { root.parseRounding(text) }
        }
        onExited: (code) => {
            if (code !== 0) console.warn("Theme: hyprctl rounding query failed")
        }
    }

    // ---------------------------------------------------------- Polling timer (2s for theme, 5s for rounding)
    Timer {
        interval: 2000
        running: true
        repeat: true
        onTriggered: {
            themeFile.reload()
        }
    }

    Timer {
        id: roundingTimer
        interval: 5000
        running: true
        repeat: true
        onTriggered: {
            if (!roundingProc.running) roundingProc.exec()
        }
    }

    property bool _firstLoad: true

    // ---------------------------------------------------------- TOML parser
    function parseTheme(raw) {
        var text = String(raw || "")
        if (!text || text.length === 0) {
            if (root._firstLoad) root.activateFallback()
            return
        }

        var parsed = {}
        var lines = text.split("\n")
        for (var i = 0; i < lines.length; i++) {
            var line = lines[i].trim()
            if (!line || line.startsWith("#")) continue
            var eq = line.indexOf("=")
            if (eq < 1) continue
            var key = line.slice(0, eq).trim()
            var value = line.slice(eq + 1).trim()
            value = value.replace(/\s+#.*$/, "")
            value = value.replace(/^["']|["']$/g, "")
            if (/^#[0-9a-fA-F]{6,8}$/.test(value)) {
                parsed[key] = value
            }
        }

        if (parsed.foreground) root.foreground = parsed.foreground
        if (parsed.background) root.background = parsed.background
        if (parsed.darker_background) root.surface = parsed.darker_background
        else if (parsed.dark_background) root.surface = parsed.dark_background
        else root.surface = parsed.background
        if (parsed.accent) root.accent = parsed.accent
        if (parsed.red) root.urgent = parsed.red
        if (parsed.muted) root.muted = parsed.muted
        if (parsed.selection) root.border = parsed.selection
        if (parsed.green) root.success = parsed.green
        if (parsed.yellow) root.warning = parsed.yellow
        if (parsed.bright_foreground) root._brightForeground = parsed.bright_foreground

        root._firstLoad = false
        root.ready = true
        root.fallbackActive = false
        console.log("Theme: loaded from", root.themePath)
    }

    // ---------------------------------------------------------- Parse hyprctl JSON output
    function parseRounding(raw) {
        try {
            var obj = JSON.parse(raw)
            var val = obj.int !== undefined ? obj.int : (obj.float !== undefined ? obj.float : 8)
            root.radius = Math.max(0, Math.min(64, Math.round(Number(val))))
            root.radiusSmall = root.radius / 2
        } catch (e) {
            console.warn("Theme: failed to parse rounding JSON:", e)
        }
    }

    // ---------------------------------------------------------- Fallback activation
    function activateFallback() {
        if (!root.fallbackActive) {
            root.fallbackActive = true
            root.ready = true
            root.foreground = root.fallbackForeground
            root.background = root.fallbackBackground
            root.surface = root.fallbackSurface
            root.accent = root.fallbackAccent
            root.urgent = root.fallbackUrgent
            root.muted = root.fallbackMuted
            root.border = root.fallbackBorder
            root.success = root.fallbackSuccess
            root.warning = root.fallbackWarning
            root.radius = root.fallbackCornerRadius
            root.radiusSmall = root.radius / 2
            console.warn("ai-card: theme data unreadable, using FALLBACK palette")
        }
    }

    // ---------------------------------------------------------- Initial load
    Component.onCompleted: {
        roundingProc.exec()
    }
}