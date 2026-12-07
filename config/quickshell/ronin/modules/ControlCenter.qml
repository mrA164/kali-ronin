import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Bluetooth
import Quickshell.Networking
import Quickshell.Services.Pipewire
import Quickshell.Services.Notifications

// Control Center: a card that slides down from the top-right under the bar.
// Two tabs: Quick (Wi-Fi, Bluetooth, volume, mute, brightness-free for now,
// power menu shortcut) and Notifications (the tracked history with clear).
//
// Opened with `qs -c ronin ipc call center toggle` (bound to Mod+C).
// Lives in its own PanelWindow, created only while open (lazy), so it costs
// nothing when closed.
Item {
    id: root
    visible: false

    property bool open: false
    property int tab: 0            // 0 = Quick, 1 = Notifications
    property var notifications: null   // set by the shell

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property real volume: sink && sink.audio ? sink.audio.volume : 0
    readonly property bool muted: sink && sink.audio ? sink.audio.muted : false

    PwObjectTracker {
        objects: root.sink ? [root.sink] : []
    }

    readonly property var btAdapter: Bluetooth.defaultAdapter
    readonly property bool btOn: btAdapter ? btAdapter.enabled : false
    readonly property bool wifiOn: Networking.wifiEnabled

    // Runs wpctl for the volume slider.
    Process {
        id: setVolume
        property string level: "0"
        command: ["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", level]
    }

    function setVolume(fraction) {
        setVolume.level = Math.max(0, Math.min(1, fraction)).toFixed(2)
        setVolume.running = true
    }

    function toggle() {
        root.open = !root.open
        if (root.open) root.tab = 0
    }

    IpcHandler {
        target: "center"
        function toggle(): void { root.toggle() }
    }

    PanelWindow {
        visible: root.open
        anchors { top: true; right: true }
        margins { top: 44; right: 12 }
        implicitWidth: 360
        implicitHeight: card.implicitHeight
        color: "transparent"
        exclusiveZone: 0
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

        Rectangle {
            id: card
            width: parent.width
            implicitHeight: content.implicitHeight + 24
            radius: Theme.radius
            color: Theme.surface
            border.width: 1
            border.color: Theme.primary

            Keys.onEscapePressed: root.toggle()

            ColumnLayout {
                id: content
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 12
                spacing: 10

                // Tabs
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    Repeater {
                        model: ["Quick", "Notifications"]
                        delegate: Rectangle {
                            required property string modelData
                            required property int index
                            Layout.fillWidth: true
                            height: 30
                            radius: Theme.radius - 2
                            color: root.tab === index ? Theme.primary : "transparent"
                            border.width: 1
                            border.color: Theme.textMuted

                            Text {
                                anchors.centerIn: parent
                                text: modelData
                                color: root.tab === index ? Theme.surface : Theme.textPrimary
                                font.family: Theme.fontUi
                                font.pixelSize: Theme.fontSize
                            }
                            MouseArea {
                                anchors.fill: parent
                                onClicked: root.tab = index
                            }
                        }
                    }
                }

                // Quick tab
                ColumnLayout {
                    visible: root.tab === 0
                    Layout.fillWidth: true
                    spacing: 10

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        Repeater {
                            model: [
                                { label: "Wi-Fi", on: root.wifiOn, toggle: function () { Networking.wifiEnabled = !Networking.wifiEnabled } },
                                { label: "Bluetooth", on: root.btOn, toggle: function () { if (root.btAdapter) root.btAdapter.enabled = !root.btAdapter.enabled } }
                            ]
                            delegate: Rectangle {
                                required property var modelData
                                Layout.fillWidth: true
                                height: 44
                                radius: Theme.radius
                                color: modelData.on ? Theme.primary : Theme.textMuted

                                Text {
                                    anchors.centerIn: parent
                                    text: modelData.label + (modelData.on ? ": on" : ": off")
                                    color: modelData.on ? Theme.surface : Theme.textPrimary
                                    font.family: Theme.fontUi
                                    font.pixelSize: Theme.fontSize
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: modelData.toggle()
                                }
                            }
                        }
                    }

                    // Volume: slider + mute button
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10

                        Rectangle {
                            width: 70
                            height: 30
                            radius: Theme.radius - 2
                            color: root.muted ? Theme.error : "transparent"
                            border.width: 1
                            border.color: root.muted ? Theme.error : Theme.textMuted

                            Text {
                                anchors.centerIn: parent
                                text: root.muted ? "muted" : "sound"
                                color: root.muted ? Theme.surface : Theme.textPrimary
                                font.family: Theme.fontUi
                                font.pixelSize: Theme.fontSize
                            }
                            MouseArea {
                                anchors.fill: parent
                                onClicked: if (root.sink && root.sink.audio) root.sink.audio.muted = !root.muted
                            }
                        }

                        Rectangle {
                            id: track
                            Layout.fillWidth: true
                            height: 8
                            radius: 4
                            color: Theme.textMuted

                            Rectangle {
                                width: track.width * Math.min(1, root.volume)
                                height: parent.height
                                radius: parent.radius
                                color: root.muted ? Theme.error : Theme.primary
                            }
                            MouseArea {
                                anchors.fill: parent
                                anchors.topMargin: -8
                                anchors.bottomMargin: -8
                                onPressed: root.setVolume(mouse.x / track.width)
                                onPositionChanged: if (pressed) root.setVolume(mouse.x / track.width)
                            }
                        }

                        Text {
                            text: Math.round(root.volume * 100) + "%"
                            color: Theme.textPrimary
                            font.family: Theme.fontMono
                            font.pixelSize: Theme.fontSize
                        }
                    }

                    // Power menu shortcut
                    Rectangle {
                        Layout.fillWidth: true
                        height: 34
                        radius: Theme.radius
                        color: "transparent"
                        border.width: 1
                        border.color: Theme.textMuted

                        Text {
                            anchors.centerIn: parent
                            text: "Power menu  (Mod+Esc)"
                            color: Theme.textPrimary
                            font.family: Theme.fontUi
                            font.pixelSize: Theme.fontSize
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                root.toggle()
                                powerOpen.running = true
                            }
                        }
                    }
                    Process {
                        id: powerOpen
                        command: ["qs", "-c", "ronin", "ipc", "call", "power", "toggle"]
                    }
                }

                // Notifications tab
                ColumnLayout {
                    visible: root.tab === 1
                    Layout.fillWidth: true
                    spacing: 6

                    Text {
                        visible: !root.notifications || root.notifications.count === 0
                        text: "No notifications"
                        color: Theme.textMuted
                        font.family: Theme.fontUi
                        font.pixelSize: Theme.fontSize
                    }

                    Repeater {
                        model: root.notifications && root.notifications.server
                               ? root.notifications.server.trackedNotifications.values.slice(0, 12)
                               : []
                        delegate: Rectangle {
                            required property var modelData
                            Layout.fillWidth: true
                            implicitHeight: col.implicitHeight + 12
                            radius: Theme.radius - 2
                            color: Theme.surface
                            border.width: 1
                            border.color: Theme.textMuted

                            Column {
                                id: col
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.top: parent.top
                                anchors.margins: 6
                                spacing: 2

                                Text {
                                    width: parent.width
                                    text: modelData.appName || "notification"
                                    color: Theme.textMuted
                                    font.family: Theme.fontMono
                                    font.pixelSize: Theme.fontSize - 1
                                    elide: Text.ElideRight
                                }
                                Text {
                                    width: parent.width
                                    text: modelData.summary
                                    color: Theme.textPrimary
                                    font.family: Theme.fontUi
                                    font.pixelSize: Theme.fontSize
                                    font.bold: true
                                    wrapMode: Text.Wrap
                                }
                            }
                        }
                    }

                    Rectangle {
                        visible: root.notifications && root.notifications.count > 0
                        Layout.fillWidth: true
                        height: 30
                        radius: Theme.radius - 2
                        color: "transparent"
                        border.width: 1
                        border.color: Theme.textMuted

                        Text {
                            anchors.centerIn: parent
                            text: "Clear all"
                            color: Theme.textPrimary
                            font.family: Theme.fontUi
                            font.pixelSize: Theme.fontSize
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: root.notifications.clearAll()
                        }
                    }
                }
            }
        }
    }
}
