import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Notifications

// Notification history: a full list of tracked notifications, newest first.
// Each card can be closed on its own; "Clear all" empties the list.
// Opened with `qs -c ronin ipc call history toggle` (bound to Mod+N).
// The window exists only while open.
Item {
    id: root
    visible: false

    property bool open: false
    property var notifications: null   // set by the shell

    function toggle() {
        root.open = !root.open
    }

    IpcHandler {
        target: "history"
        function toggle(): void { root.toggle() }
    }

    PanelWindow {
        visible: root.open
        anchors { top: true; bottom: true; right: true }
        margins { top: 44; bottom: 12; right: 12 }
        implicitWidth: 380
        color: "transparent"
        exclusiveZone: 0
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

        Rectangle {
            anchors.fill: parent
            radius: Theme.radiusCard
            color: Theme.surface
            border.width: Theme.borderWidth
            border.color: Theme.primary

            Keys.onEscapePressed: root.toggle()

            // Header: title and clear all.
            RowLayout {
                id: header
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 12
                spacing: 8

                Text {
                    Layout.fillWidth: true
                    text: "Notifications"
                    color: Theme.textPrimary
                    font.family: Theme.fontUi
                    font.pixelSize: Theme.fontTitle
                    font.bold: true
                }
                Rectangle {
                    visible: root.notifications && root.notifications.count > 0
                    width: 96
                    height: 26
                    radius: Theme.radiusChip
                    color: "transparent"
                    border.width: Theme.borderWidth
                    border.color: Theme.textMuted
                    Text {
                        anchors.centerIn: parent
                        text: "Clear all"
                        color: Theme.textPrimary
                        font.family: Theme.fontUi
                        font.pixelSize: Theme.fontSmall
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: root.notifications.clearAll()
                    }
                }
            }

            Text {
                anchors.centerIn: parent
                visible: !root.notifications || root.notifications.count === 0
                text: "No notifications"
                color: Theme.textMuted
                font.family: Theme.fontUi
                font.pixelSize: Theme.fontBody
            }

            ListView {
                id: list
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: header.bottom
                anchors.bottom: parent.bottom
                anchors.margins: 12
                anchors.topMargin: 10
                clip: true
                spacing: 8
                model: root.notifications ? root.notifications.history : []

                delegate: Rectangle {
                    required property var modelData
                    width: list.width
                    implicitHeight: col.implicitHeight + 16
                    radius: Theme.radiusChip
                    color: Theme.surfaceContainer
                    border.width: Theme.borderWidth
                    border.color: modelData.urgency === NotificationUrgency.Critical
                                  ? Theme.error : Theme.textMuted

                    Column {
                        id: col
                        anchors.left: parent.left
                        anchors.right: closeBtn.left
                        anchors.top: parent.top
                        anchors.margins: 8
                        anchors.rightMargin: 8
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
                        Text {
                            visible: modelData.body !== ""
                            width: parent.width
                            text: modelData.body
                            color: Theme.textPrimary
                            font.family: Theme.fontUi
                            font.pixelSize: Theme.fontSmall
                            wrapMode: Text.Wrap
                            textFormat: Text.PlainText
                        }
                    }

                    // Close this one.
                    Rectangle {
                        id: closeBtn
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: 6
                        width: 22
                        height: 22
                        radius: 11
                        color: "transparent"
                        border.width: Theme.borderWidth
                        border.color: Theme.textMuted
                        Text {
                            anchors.centerIn: parent
                            text: "x"
                            color: Theme.textMuted
                            font.family: Theme.fontUi
                            font.pixelSize: Theme.fontSmall
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: root.notifications.dismissOne(modelData)
                        }
                    }
                }
            }
        }
    }
}
