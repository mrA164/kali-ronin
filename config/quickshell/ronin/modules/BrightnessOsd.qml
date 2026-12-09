import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// On-screen display for backlight level. Appears when the sysfs brightness
// file changes (inotify, no polling), then hides after a short delay.
// Shows nothing when there is no backlight (desktop, VM).
Item {
    id: root
    visible: false

    property string device: ""
    property real level: 0
    property bool armed: false
    property bool shown: false

    Timer {
        id: startup
        interval: 2500
        running: true
        onTriggered: root.armed = true
    }

    Timer {
        id: hide
        interval: 1400
        onTriggered: root.shown = false
    }

    onLevelChanged: notify()

    function notify() {
        if (!armed || device === "") return
        shown = true
        hide.restart()
    }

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

    Variants {
        model: Quickshell.screens

        PanelWindow {
            required property var modelData
            screen: modelData
            anchors { bottom: true; left: true; right: true }
            margins { bottom: 80 }
            implicitHeight: 44
            implicitWidth: 280
            color: "transparent"
            exclusiveZone: 0
            visible: root.shown
            WlrLayershell.layer: WlrLayer.Overlay

            Rectangle {
                anchors.fill: parent
                anchors.horizontalCenter: parent.horizontalCenter
                radius: Theme.radius
                color: Theme.surface
                border.width: 1
                border.color: Theme.primary

                Text {
                    id: label
                    anchors.left: parent.left
                    anchors.leftMargin: 14
                    anchors.verticalCenter: parent.verticalCenter
                    text: "brightness " + Math.round(root.level * 100) + "%"
                    color: Theme.textPrimary
                    font.family: Theme.fontMono
                    font.pixelSize: Theme.fontSize + 1
                }

                Rectangle {
                    anchors.left: label.right
                    anchors.leftMargin: 14
                    anchors.right: parent.right
                    anchors.rightMargin: 14
                    anchors.verticalCenter: parent.verticalCenter
                    height: 6
                    radius: 3
                    color: Theme.textMuted

                    Rectangle {
                        width: parent.width * Math.min(1, root.level)
                        height: parent.height
                        radius: parent.radius
                        color: Theme.primary
                    }
                }
            }
        }
    }
}
