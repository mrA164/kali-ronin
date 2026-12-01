import QtQuick
import Quickshell.Services.UPower

// Battery charge from UPower events.
Text {
    readonly property var battery: UPower.displayDevice
    readonly property int percent: battery ? Math.round(battery.percentage * 100) : 0
    readonly property bool charging: battery ? battery.state === UPowerDeviceState.Charging : false

    text: (charging ? "bat+ " : "bat ") + percent + "%"
    color: percent <= 15 && !charging ? Theme.error : Theme.textPrimary
    font.family: Theme.fontMono
    font.pixelSize: Theme.fontSize
}
