import QtQuick
import Quickshell.Bluetooth

// Bluetooth power state from BlueZ events.
Text {
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool powered: adapter ? adapter.enabled : false

    text: powered ? "bt: on" : "bt: off"
    color: powered ? Theme.textPrimary : Theme.textMuted
    font.family: Theme.fontMono
    font.pixelSize: Theme.fontSize
}
