import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io

// Application launcher: a search box over the installed .desktop entries.
// Open it with the IPC call `qs -c ronin ipc call launcher toggle` (bound in
// niri). Enter runs the first match, Escape closes it, typing filters.
//
// The app list is read once after DesktopEntries reports it (it fills in
// asynchronously). Hidden entries (noDisplay) are skipped.
Item {
    id: root
    visible: false

    property bool open: false
    property string query: ""
    property var apps: []

    function refresh() {
        const all = DesktopEntries.applications.values
        const visible = []
        for (let i = 0; i < all.length; i++) {
            if (!all[i].noDisplay && all[i].name) visible.push(all[i])
        }
        visible.sort((a, b) => a.name.localeCompare(b.name))
        root.apps = visible
    }

    Connections {
        target: DesktopEntries
        function onApplicationsChanged() { root.refresh() }
    }

    Component.onCompleted: refresh()

    // Filter by name, generic name and keywords. Case-insensitive substring.
    function matches(app, q) {
        if (q === "") return true
        const needle = q.toLowerCase()
        const hay = [app.name, app.genericName || "", (app.keywords || []).join(" ")]
                    .join(" ").toLowerCase()
        return hay.indexOf(needle) !== -1
    }

    readonly property var results: {
        const out = []
        for (let i = 0; i < apps.length; i++) {
            if (matches(apps[i], query)) out.push(apps[i])
        }
        return out.slice(0, 50)
    }

    function toggle() {
        root.open = !root.open
        if (!root.open) root.query = ""
    }

    function launchFirst() {
        if (results.length > 0) {
            results[0].execute()
            root.open = false
            root.query = ""
        }
    }

    IpcHandler {
        target: "launcher"
        function toggle(): void { root.toggle() }
    }

    PanelWindow {
        id: win
        visible: root.open
        anchors { top: true; bottom: true; left: true; right: true }
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
        exclusiveZone: 0
        color: "transparent"

        // Click outside the panel closes the launcher.
        MouseArea {
            anchors.fill: parent
            onClicked: root.toggle()
        }

        Rectangle {
            id: panel
            width: 560
            height: Math.min(520, 80 + list.contentHeight)
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            anchors.topMargin: 120
            radius: Theme.radiusCard
            color: Theme.surface
            border.width: Theme.borderWidth
            border.color: Theme.primary

            // Swallow clicks inside the panel so they do not close it.
            MouseArea { anchors.fill: parent }

            TextInput {
                id: input
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 16
                height: 36
                focus: root.open
                text: root.query
                color: Theme.textPrimary
                font.family: Theme.fontUi
                font.pixelSize: Theme.fontTitle + 1
                onTextChanged: root.query = text
                Keys.onEscapePressed: root.toggle()
                Keys.onReturnPressed: root.launchFirst()
                Keys.onEnterPressed: root.launchFirst()
                Keys.onDownPressed: list.incrementCurrentIndex()
                Keys.onUpPressed: list.decrementCurrentIndex()

                Text {
                    visible: input.text === ""
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Search applications"
                    color: Theme.textMuted
                    font: input.font
                }
            }

            ListView {
                id: list
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: input.bottom
                anchors.topMargin: 12
                anchors.leftMargin: 8
                anchors.rightMargin: 8
                height: contentHeight
                interactive: false
                currentIndex: 0
                model: root.results

                delegate: Rectangle {
                    required property var modelData
                    required property int index
                    width: list.width
                    height: 34
                    radius: Theme.radiusChip
                    color: index === list.currentIndex ? Theme.primary : "transparent"

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.leftMargin: 10
                        text: modelData.name
                        color: index === list.currentIndex ? Theme.surface : Theme.textPrimary
                        font.family: Theme.fontUi
                        font.pixelSize: Theme.fontBody + 1
                    }

                    MouseArea {
                        anchors.fill: parent
                        onClicked: {
                            modelData.execute()
                            root.open = false
                            root.query = ""
                        }
                    }
                }
            }
        }
    }
}
