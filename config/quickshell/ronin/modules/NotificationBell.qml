import QtQuick

// Bell with the number of tracked notifications. Hidden when there are none.
// Click clears the history (the full list panel comes next).
Text {
    id: root
    // Plain values, so the bell does not depend on the owner object's shape.
    property int count: 0
    property var onClear: null

    visible: count > 0
    text: "notif " + count
    color: Theme.textPrimary
    font.family: Theme.fontMono
    font.pixelSize: Theme.fontSize

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: if (root.onClear) root.onClear()
    }
}
