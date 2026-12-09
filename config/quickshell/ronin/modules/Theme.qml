pragma Singleton
import QtQuick

// Colors and sizes for the whole shell.
//
// Colors come from the palette written by scripts/palette.py to
// ~/.local/state/ronin/palette.json. PaletteFile watches that file, so a new
// wallpaper updates the bar without a restart. If the file is missing, the
// fallback values below are used.
QtObject {
    id: root

    // Matugen roles. Empty until PaletteFile reports a palette.
    property var roles: ({})

    function role(name, fallback) {
        return roles[name] !== undefined ? roles[name] : fallback
    }

    readonly property color surface: role("surface", "#101418")
    readonly property color textPrimary: role("on_surface", "#e1e2e8")
    readonly property color textMuted: role("on_surface_variant", "#c1c7ce")
    readonly property color primary: role("primary", "#a0cafd")
    readonly property color tertiary: role("tertiary", "#ddbce0")
    readonly property color error: role("error", "#ffb4ab")
    readonly property color secondary: role("secondary", "#bcc7db")
    readonly property color surfaceContainer: role("surface_container", "#1e1b1f")

    readonly property string fontUi: "system-ui"
    readonly property string fontMono: "JetBrains Mono"
    // Status icons (Material Design Icons, package fonts-materialdesignicons-webfont).
    readonly property string fontIcons: "Material Design Icons"
    readonly property int fontSize: 12
    readonly property int radius: 8

    // Card scale: one set of spacing, radii and text sizes for every card.
    readonly property int space1: 4
    readonly property int space2: 8
    readonly property int space3: 12
    readonly property int space4: 16
    readonly property int radiusCard: 8
    readonly property int radiusChip: 6
    readonly property int borderWidth: 1
    readonly property int fontSmall: fontSize - 1
    readonly property int fontBody: fontSize
    readonly property int fontTitle: fontSize + 2

    // Bar layout. Sizes live here only; theme/theme.toml holds colors and roles.
    readonly property int barHeight: 36
    readonly property int barPadding: 14
    readonly property int barSpacing: 10

    // Motion. Off in lite mode (the default): windows appear at once.
    readonly property bool animations: false
    readonly property int motion: 180
}
