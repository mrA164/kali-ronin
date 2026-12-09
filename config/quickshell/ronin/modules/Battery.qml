import QtQuick
import Quickshell.Services.UPower

// Battery charge from UPower events.
StatusChip {
    readonly property var battery: UPower.displayDevice
    readonly property int percent: battery ? Math.round(battery.percentage * 100) : 0
    readonly property bool charging: battery ? battery.state === UPowerDeviceState.Charging : false

    icon: charging ? "\u{F0084}" : "\u{F0079}"
    value: percent + "%"
    tint: percent <= 15 && !charging ? Theme.error : Theme.textPrimary
}
