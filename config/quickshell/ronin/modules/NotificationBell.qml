import QtQuick

// Bell with the number of tracked notifications. Hidden when there are none.
// Click clears the history (the full list panel comes next).
StatusChip {
    id: root
    // Plain values, so the bell does not depend on the owner object's shape.
    property int count: 0
    property var onClear: null

    visible: count > 0
    icon: "\u{F009C}"
    value: String(root.count)

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: if (root.onClear) root.onClear()
    }
}
