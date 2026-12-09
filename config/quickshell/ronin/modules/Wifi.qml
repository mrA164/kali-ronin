import QtQuick
import Quickshell.Networking

// Wi-Fi state from NetworkManager events.
StatusChip {
    readonly property var wifi: Networking.devices.values.find(d => d.type === NetworkDevice.Wifi) || null
    readonly property bool connected: wifi ? wifi.connected : false

    icon: connected ? "\u{F05A9}" : "\u{F05AA}"
    tint: connected ? Theme.textPrimary : Theme.textMuted
}
