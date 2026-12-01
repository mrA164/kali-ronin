import QtQuick
import Quickshell.Io

// Backlight level from sysfs. Changes are read when the panel receives a
// notification from the backlight file (inotify via Quickshell FileView),
// not on a timer.
Text {
    id: root
    property real level: 0
    text: "brt: " + Math.round(level * 100) + "%"
    color: Theme.textPrimary
    font.family: Theme.fontMono
    font.pixelSize: Theme.fontSize

    FileView {
        id: brightness
        path: "/sys/class/backlight/intel_backlight/brightness"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.updateLevel()
    }
    FileView {
        id: maxBrightness
        path: "/sys/class/backlight/intel_backlight/max_brightness"
        onLoaded: root.updateLevel()
    }

    function updateLevel() {
        const cur = parseFloat(brightness.text())
        const max = parseFloat(maxBrightness.text())
        if (!isNaN(cur) && !isNaN(max) && max > 0) root.level = cur / max
    }
}
