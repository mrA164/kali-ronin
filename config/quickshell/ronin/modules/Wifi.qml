import QtQuick
import Quickshell.Networking

// Wi-Fi state from NetworkManager events.
Text {
    readonly property var wifi: Networking.devices.values.find(d => d.type === NetworkDevice.Wifi) || null
    readonly property bool connected: wifi ? wifi.connected : false

    text: connected ? "wifi: on" : "wifi: off"
    color: connected ? Theme.textPrimary : Theme.textMuted
    font.family: Theme.fontMono
    font.pixelSize: Theme.fontSize
}
