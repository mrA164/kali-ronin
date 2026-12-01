import QtQuick

// Date and time. The only timer in the bar: it fires once per minute.
Text {
    color: Theme.textPrimary
    font.family: Theme.fontUi
    font.pixelSize: Theme.fontSize

    function refresh() {
        text = Qt.formatDateTime(new Date(), "ddd d MMM  HH:mm")
    }
    Component.onCompleted: refresh()

    Timer {
        interval: 60000
        running: true
        repeat: true
        onTriggered: parent.refresh()
    }
}
