import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Pipewire

// On-screen display for output volume. Appears when the volume or mute state
// changes (PipeWire events, no polling), then hides after a short delay.
// Placed at the bottom centre of each output.
Item {
    id: root
    visible: false

    readonly property var sink: Pipewire.defaultAudioSink

    // PipeWire nodes only report live values while they are tracked.
    PwObjectTracker {
        objects: root.sink ? [root.sink] : []
    }

    readonly property real volume: sink && sink.audio ? sink.audio.volume : 0
    readonly property bool muted: sink && sink.audio ? sink.audio.muted : false

    // Skip the first value the shell reads at startup, so the OSD does not
    // flash on login.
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

    onVolumeChanged: notify()
    onMutedChanged: notify()

    function notify() {
        if (!armed) return
        shown = true
        hide.restart()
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
            border.color: root.muted ? Theme.error : Theme.primary

            Text {
                id: label
                anchors.left: parent.left
                anchors.leftMargin: 14
                anchors.verticalCenter: parent.verticalCenter
                text: root.muted ? "muted" : "volume " + Math.round(root.volume * 100) + "%"
                color: root.muted ? Theme.error : Theme.textPrimary
                font.family: Theme.fontMono
                font.pixelSize: Theme.fontSize + 1
            }

            // Level bar.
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
                    width: parent.width * Math.min(1, root.volume)
                    height: parent.height
                    radius: parent.radius
                    color: root.muted ? Theme.error : Theme.primary
                }
            }
        }
    }
    }
}
