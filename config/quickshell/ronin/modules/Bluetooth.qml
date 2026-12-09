import QtQuick
import Quickshell.Bluetooth

// Bluetooth power state from BlueZ events.
StatusChip {
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool powered: adapter ? adapter.enabled : false

    icon: powered ? "\u{F00AF}" : "\u{F00B2}"
    tint: powered ? Theme.textPrimary : Theme.textMuted
}
