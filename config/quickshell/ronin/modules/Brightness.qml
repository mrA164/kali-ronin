import QtQuick
import Quickshell
import Quickshell.Io

// Backlight level from sysfs. Uses the first backlight device found, so it
// works with intel_backlight, amdgpu_bl0 and others. Re-reads when the file
// changes (inotify), no polling. Shows nothing when there is no backlight
// (e.g. a desktop or a VM).
Text {
    id: root
    property string device: ""
    property real level: 0

    visible: device !== ""
    text: "brt: " + Math.round(level * 100) + "%"
    color: Theme.textPrimary
    font.family: Theme.fontMono
    font.pixelSize: Theme.fontSize

    // Find the first backlight device.
    Process {
        id: finder
        command: ["sh", "-c", "ls /sys/class/backlight 2>/dev/null | head -n 1"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                const name = text.trim()
                if (name !== "") root.device = "/sys/class/backlight/" + name
            }
        }
    }

    FileView {
        id: brightness
        path: root.device !== "" ? root.device + "/brightness" : ""
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.updateLevel()
    }
    FileView {
        id: maxBrightness
        path: root.device !== "" ? root.device + "/max_brightness" : ""
        onLoaded: root.updateLevel()
    }

    function updateLevel() {
        const cur = parseFloat(brightness.text())
        const max = parseFloat(maxBrightness.text())
        if (!isNaN(cur) && !isNaN(max) && max > 0) root.level = cur / max
    }
}
