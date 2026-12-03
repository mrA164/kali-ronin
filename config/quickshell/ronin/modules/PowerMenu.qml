import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// Power menu: lock, log out of niri, reboot, power off, cancel.
// Opened with `qs -c ronin ipc call power toggle` (bound to Mod+Escape).
// Actions run through systemctl, so they go through the normal logind
// permission checks. Nothing is run without a click.
Item {
    id: root
    visible: false

    property bool open: false
    property int selected: 0

    readonly property var items: [
        { label: "Lock", run: function () { lockRunner.running = true } },
        { label: "Log out", run: function () { logoutRunner.running = true } },
        { label: "Reboot", run: function () { rebootRunner.running = true } },
        { label: "Power off", run: function () { poweroffRunner.running = true } },
        { label: "Cancel", run: function () { } }
    ]

    Process { id: lockRunner; command: ["qs", "-c", "ronin", "ipc", "call", "lock", "lock"] }
    Process { id: logoutRunner; command: ["niri", "msg", "action", "quit", "--skip-confirmation"] }
    Process { id: rebootRunner; command: ["systemctl", "reboot"] }
    Process { id: poweroffRunner; command: ["systemctl", "poweroff"] }

    function toggle() {
        root.open = !root.open
        root.selected = 0
    }

    function activate(index) {
        const item = root.items[index]
        root.open = false
        if (item) item.run()
    }

    IpcHandler {
        target: "power"
        function toggle(): void { root.toggle() }
    }

    PanelWindow {
        visible: root.open
        anchors { top: true; bottom: true; left: true; right: true }
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
        exclusiveZone: 0
        color: "transparent"

        // Click outside closes the menu.
        MouseArea {
            anchors.fill: parent
            onClicked: root.toggle()
        }

        Rectangle {
            width: 260
            height: column.implicitHeight + 24
            anchors.centerIn: parent
            radius: Theme.radius
            color: Theme.surface
            border.width: 1
            border.color: Theme.primary

            // Keys: Up/Down move, Enter runs, Escape closes.
            focus: root.open
            Keys.onEscapePressed: root.toggle()
            Keys.onUpPressed: root.selected = Math.max(0, root.selected - 1)
            Keys.onDownPressed: root.selected = Math.min(root.items.length - 1, root.selected + 1)
            Keys.onReturnPressed: root.activate(root.selected)
            Keys.onEnterPressed: root.activate(root.selected)

            // Swallow clicks inside the card.
            MouseArea { anchors.fill: parent }

            Column {
                id: column
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 12
                spacing: 4

                Repeater {
                    model: root.items
                    delegate: Rectangle {
                        required property var modelData
                        required property int index
                        width: column.width
                        height: 34
                        radius: Theme.radius - 2
                        color: index === root.selected ? Theme.primary : "transparent"

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left
                            anchors.leftMargin: 12
                            text: modelData.label
                            color: index === root.selected ? Theme.surface : Theme.textPrimary
                            font.family: Theme.fontUi
                            font.pixelSize: Theme.fontSize + 1
                        }

                        MouseArea {
                            anchors.fill: parent
                            onClicked: root.activate(index)
                        }
                    }
                }
            }
        }
    }
}
