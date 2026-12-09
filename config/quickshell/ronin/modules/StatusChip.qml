import QtQuick

// One status in the bar: an icon and an optional value next to it.
// The icon uses the icon font (larger, so it reads as a symbol); the value
// uses the mono font, so numbers line up. Modules set icon, value and color.
Row {
    id: root
    spacing: 5

    property string icon: ""
    property string value: ""
    property color tint: Theme.textPrimary

    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: root.icon
        visible: root.icon !== ""
        color: root.tint
        font.family: Theme.fontIcons
        font.pixelSize: Theme.fontSize + 4
    }

    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: root.value
        visible: root.value !== ""
        color: root.tint
        font.family: Theme.fontMono
        font.pixelSize: Theme.fontSize
    }
}
