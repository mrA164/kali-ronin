import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Notifications

// Pop-up notification cards in the top-right corner, under the bar.
// Shows each new notification for its own timeout (or 5 s by default).
// Critical notifications stay until clicked. Click a card to dismiss it.
// Driven by the Notifications.arrived signal, no polling.
Item {
    id: root
    visible: false

    // Set by the shell: the Notifications object that emits arrived().
    property var source: null
    property int maxVisible: 4
    property var items: []

    Connections {
        target: root.source
        function onArrived(n) {
            const list = root.items.slice()
            list.unshift({ id: n.id, app: n.appName, summary: n.summary, body: n.body,
                           urgency: n.urgency, notif: n, added: Date.now() })
            root.items = list.slice(0, root.maxVisible)
            if (n.urgency !== NotificationUrgency.Critical) {
                const ms = n.expireTimeout > 0 ? n.expireTimeout : 5000
                expiry.createObject(root, { id: n.id, ms: ms })
            }
        }
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: win
            required property var modelData
            screen: modelData
            anchors { top: true; right: true }
            margins { top: 44; right: 12 }
            implicitWidth: 340
            implicitHeight: column.implicitHeight
            color: "transparent"
            exclusiveZone: 0
            visible: root.items.length > 0
            WlrLayershell.layer: WlrLayer.Overlay

            Column {
                id: column
                width: parent.width
                spacing: 8

                Repeater {
                    model: root.items
                    delegate: Rectangle {
                        required property var modelData
                        width: 340
                        implicitHeight: body.implicitHeight + 20
                        radius: Theme.radius
                        color: Theme.surface
                        border.width: 1
                        border.color: modelData.urgency === NotificationUrgency.Critical
                                      ? Theme.error : Theme.textMuted

                        Column {
                            id: body
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.margins: 10
                            spacing: 4

                            Text {
                                width: parent.width
                                text: modelData.app !== "" ? modelData.app : "notification"
                                color: Theme.textMuted
                                font.family: Theme.fontMono
                                font.pixelSize: Theme.fontSize - 1
                                elide: Text.ElideRight
                            }
                            Text {
                                width: parent.width
                                text: modelData.summary
                                color: modelData.urgency === NotificationUrgency.Critical
                                       ? Theme.error : Theme.textPrimary
                                font.family: Theme.fontUi
                                font.pixelSize: Theme.fontSize + 1
                                font.bold: true
                                wrapMode: Text.Wrap
                            }
                            Text {
                                visible: modelData.body !== ""
                                width: parent.width
                                text: modelData.body
                                color: Theme.textPrimary
                                font.family: Theme.fontUi
                                font.pixelSize: Theme.fontSize
                                wrapMode: Text.Wrap
                                textFormat: Text.PlainText
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.dismiss(modelData.id)
                        }
                    }
                }
            }
        }
    }


    function dismiss(id) {
        root.items = root.items.filter(i => i.id !== id)
    }

    Component {
        id: expiry
        Timer {
            property int id: 0
            property int ms: 5000
            interval: ms
            running: true
            repeat: false
            onTriggered: { root.dismiss(id); destroy() }
        }
    }

}
