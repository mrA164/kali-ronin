pragma Singleton
import QtQuick

// Colors and sizes for the whole shell. Values are placeholders until the
// generated palette (scripts/palette.py) is wired in at stage 3.
QtObject {
    readonly property color surface: "#101418"
    readonly property color textPrimary: "#e1e2e8"
    readonly property color textMuted: "#c1c7ce"
    readonly property color primary: "#a0cafd"
    readonly property color tertiary: "#ddbce0"
    readonly property color error: "#ffb4ab"

    readonly property string fontUi: "system-ui"
    readonly property string fontMono: "JetBrainsMono Nerd Font"
    readonly property int fontSize: 11
    readonly property int radius: 8
}
