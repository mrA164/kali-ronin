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
    property bool editing: false   // edit mode: reorder and show/hide blocks
    property var notifications: null   // set by the shell

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property real volume: sink && sink.audio ? sink.audio.volume : 0
    readonly property bool muted: sink && sink.audio ? sink.audio.muted : false

    PwObjectTracker {
        objects: root.sink ? [root.sink] : []
    }

    // Layout: which blocks, in what order. Edited from the Control Center.
    CcLayout { id: layout }

    // Component for each block id. Unknown ids show nothing.
    function blockFor(id) {
        if (id === "wifi") return wifiBlock
        if (id === "bluetooth") return bluetoothBlock
        if (id === "volume") return volumeBlock
        if (id === "power") return powerBlock
        if (id === "notifications") return notificationsBlock
        return null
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

    Component {
        id: wifiBlock
        Rectangle {
            width: parent ? parent.width : 300
            height: 44
            radius: Theme.radiusCard
            color: root.wifiOn ? Theme.primary : Theme.textMuted
            Text {
                anchors.centerIn: parent
                text: "Wi-Fi" + (root.wifiOn ? ": on" : ": off")
                color: root.wifiOn ? Theme.surface : Theme.textPrimary
                font.family: Theme.fontUi
                font.pixelSize: Theme.fontBody
            }
            MouseArea {
                anchors.fill: parent
                onClicked: Networking.wifiEnabled = !Networking.wifiEnabled
            }
        }
    }

    Component {
        id: bluetoothBlock
        Rectangle {
            width: parent ? parent.width : 300
            height: 44
            radius: Theme.radiusCard
            color: root.btOn ? Theme.primary : Theme.textMuted
            Text {
                anchors.centerIn: parent
                text: "Bluetooth" + (root.btOn ? ": on" : ": off")
                color: root.btOn ? Theme.surface : Theme.textPrimary
                font.family: Theme.fontUi
                font.pixelSize: Theme.fontBody
            }
            MouseArea {
                anchors.fill: parent
                onClicked: if (root.btAdapter) root.btAdapter.enabled = !root.btAdapter.enabled
            }
        }
    }

    Component {
        id: volumeBlock
        Row {
            width: parent ? parent.width : 300
            spacing: 10
            Rectangle {
                width: 70
                height: 30
                radius: Theme.radiusChip
                color: root.muted ? Theme.error : "transparent"
                border.width: Theme.borderWidth
                border.color: root.muted ? Theme.error : Theme.textMuted
                Text {
                    anchors.centerIn: parent
                    text: root.muted ? "muted" : "sound"
                    color: root.muted ? Theme.surface : Theme.textPrimary
                    font.family: Theme.fontUi
                    font.pixelSize: Theme.fontBody
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: if (root.sink && root.sink.audio) root.sink.audio.muted = !root.muted
                }
            }
            Rectangle {
                id: track
                width: parent.width - 70 - 10 - 44
                anchors.verticalCenter: parent.verticalCenter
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
                width: 44
                text: Math.round(root.volume * 100) + "%"
                color: Theme.textPrimary
                font.family: Theme.fontMono
                font.pixelSize: Theme.fontBody
            }
        }
    }

    Component {
        id: powerBlock
        Rectangle {
            width: parent ? parent.width : 300
            height: 34
            radius: Theme.radiusCard
            color: "transparent"
            border.width: Theme.borderWidth
            border.color: Theme.textMuted
            Text {
                anchors.centerIn: parent
                text: "Power menu  (Mod+Esc)"
                color: Theme.textPrimary
                font.family: Theme.fontUi
                font.pixelSize: Theme.fontBody
            }
            MouseArea {
                anchors.fill: parent
                onClicked: {
                    root.toggle()
                    powerOpen.running = true
                }
            }
        }
    }

    Component {
        id: notificationsBlock
        Text {
            width: parent ? parent.width : 300
            text: root.notifications && root.notifications.count > 0
                  ? root.notifications.count + " notification(s) — see the Notifications tab"
                  : "No notifications"
            color: Theme.textMuted
            font.family: Theme.fontUi
            font.pixelSize: Theme.fontBody
            wrapMode: Text.Wrap
        }
    }

    Process {
        id: powerOpen
        command: ["qs", "-c", "ronin", "ipc", "call", "power", "toggle"]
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
            radius: Theme.radiusCard
            color: Theme.surface
            border.width: Theme.borderWidth
            border.color: Theme.primary
            opacity: root.open ? 1 : 0
            Behavior on opacity {
                enabled: Theme.animations
                NumberAnimation { duration: Theme.motion; easing.type: Easing.OutCubic }
            }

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
                            radius: Theme.radiusChip
                            color: root.tab === index ? Theme.primary : "transparent"
                            border.width: Theme.borderWidth
                            border.color: Theme.textMuted

                            Text {
                                anchors.centerIn: parent
                                text: modelData
                                color: root.tab === index ? Theme.surface : Theme.textPrimary
                                font.family: Theme.fontUi
                                font.pixelSize: Theme.fontBody
                            }
                            MouseArea {
                                anchors.fill: parent
                                onClicked: root.tab = index
                            }
                        }
                    }
                }

                // Quick tab: blocks in the order and visibility of the layout.
                ColumnLayout {
                    visible: root.tab === 0
                    Layout.fillWidth: true
                    spacing: 10

                    // Edit toggle: shows the layout controls under each block.
                    Rectangle {
                        Layout.fillWidth: true
                        height: 26
                        radius: Theme.radiusChip
                        color: "transparent"
                        border.width: Theme.borderWidth
                        border.color: Theme.textMuted
                        Text {
                            anchors.centerIn: parent
                            text: root.editing ? "Done" : "Edit layout"
                            color: Theme.textPrimary
                            font.family: Theme.fontUi
                            font.pixelSize: Theme.fontSmall
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: root.editing = !root.editing
                        }
                    }

                    // Shown blocks, in the layout's order.
                    Repeater {
                        model: layout.shown
                        delegate: Column {
                            required property var modelData
                            required property int index
                            Layout.fillWidth: true
                            spacing: 4

                            Loader {
                                width: parent.width
                                sourceComponent: root.blockFor(modelData.id)
                            }

                            // Edit controls for this block. Index in the full
                            // layout, not in the shown subset.
                            Row {
                                visible: root.editing
                                spacing: 6
                                readonly property int full: layout.blocks.findIndex(b => b.id === modelData.id)

                                Rectangle {
                                    width: 56; height: 22; radius: 4
                                    color: "transparent"; border.width: Theme.borderWidth; border.color: Theme.textMuted
                                    Text { anchors.centerIn: parent; text: "up"; color: Theme.textPrimary; font.pixelSize: Theme.fontSmall; font.family: Theme.fontUi }
                                    MouseArea { anchors.fill: parent; onClicked: layout.move(parent.parent.full, -1) }
                                }
                                Rectangle {
                                    width: 56; height: 22; radius: 4
                                    color: "transparent"; border.width: Theme.borderWidth; border.color: Theme.textMuted
                                    Text { anchors.centerIn: parent; text: "down"; color: Theme.textPrimary; font.pixelSize: Theme.fontSmall; font.family: Theme.fontUi }
                                    MouseArea { anchors.fill: parent; onClicked: layout.move(parent.parent.full, 1) }
                                }
                                Rectangle {
                                    width: 80; height: 22; radius: 4
                                    color: "transparent"; border.width: Theme.borderWidth; border.color: Theme.textMuted
                                    Text { anchors.centerIn: parent; text: "hide"; color: Theme.textPrimary; font.pixelSize: Theme.fontSmall; font.family: Theme.fontUi }
                                    MouseArea { anchors.fill: parent; onClicked: layout.setEnabled(parent.parent.full, false) }
                                }
                            }
                        }
                    }

                    // Blocks turned off in the layout can be shown again.
                    Repeater {
                        model: root.editing ? layout.blocks.filter(b => !b.enabled) : []
                        delegate: Rectangle {
                            required property var modelData
                            required property int index
                            Layout.fillWidth: true
                            height: 26
                            radius: Theme.radiusChip
                            color: "transparent"
                            border.width: Theme.borderWidth
                            border.color: Theme.textMuted
                            Text {
                                anchors.centerIn: parent
                                text: "show " + layout.labelFor(modelData.id)
                                color: Theme.textMuted
                                font.family: Theme.fontUi
                                font.pixelSize: Theme.fontSmall
                            }
                            MouseArea {
                                anchors.fill: parent
                                onClicked: layout.setEnabled(layout.blocks.findIndex(b => b.id === modelData.id), true)
                            }
                        }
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
                        font.pixelSize: Theme.fontBody
                    }

                    Repeater {
                        model: root.notifications && root.notifications.server
                               ? root.notifications.server.trackedNotifications.values.slice(0, 12)
                               : []
                        delegate: Rectangle {
                            required property var modelData
                            Layout.fillWidth: true
                            implicitHeight: col.implicitHeight + 12
                            radius: Theme.radiusChip
                            color: Theme.surface
                            border.width: Theme.borderWidth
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
                                    font.pixelSize: Theme.fontSmall
                                    elide: Text.ElideRight
                                }
                                Text {
                                    width: parent.width
                                    text: modelData.summary
                                    color: Theme.textPrimary
                                    font.family: Theme.fontUi
                                    font.pixelSize: Theme.fontBody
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
                        radius: Theme.radiusChip
                        color: "transparent"
                        border.width: Theme.borderWidth
                        border.color: Theme.textMuted

                        Text {
                            anchors.centerIn: parent
                            text: "Clear all"
                            color: Theme.textPrimary
                            font.family: Theme.fontUi
                            font.pixelSize: Theme.fontBody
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
