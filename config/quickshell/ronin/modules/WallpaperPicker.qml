import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// Wallpaper picker: a grid of images from the wallpaper folder. Click one to
// set it: the same as running ronin-wallpaper, so the palette and every
// themed app update.
//
// Folder: $RONIN_WALLPAPERS, else ~/Pictures/Wallpapers if it exists, else
// the first of the fallback folders below that has images.
// Open with `qs -c ronin ipc call wallpapers toggle` (bound to Mod+W).
Item {
    id: root
    visible: false

    property bool open: false
    property var files: []
    property string folder: ""

    readonly property var fallbacks: [
        Quickshell.env("HOME") + "/Pictures/Wallpapers",
        "/media/sf_share-VBOX/niri"
    ]

    // Pick the folder once: env override, then the first existing fallback.
    Process {
        id: pickFolder
        command: ["sh", "-c",
            "if [ -n \"$RONIN_WALLPAPERS\" ] && [ -d \"$RONIN_WALLPAPERS\" ]; then echo \"$RONIN_WALLPAPERS\";"
            + " elif [ -d \"$HOME/Pictures/Wallpapers\" ]; then echo \"$HOME/Pictures/Wallpapers\";"
            + " elif [ -d \"/media/sf_share-VBOX/niri\" ]; then echo \"/media/sf_share-VBOX/niri\"; fi"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                root.folder = text.trim()
                root.scan()
            }
        }
    }

    // List images in the folder (not recursive, sorted by name).
    Process {
        id: lister
        property string dir: ""
        command: ["sh", "-c",
            "find \"" + dir + "\" -maxdepth 1 -type f \\( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \\) | sort"]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.split("\n").filter(l => l.trim() !== "")
                root.files = lines
            }
        }
    }

    function scan() {
        if (root.folder === "") return
        lister.dir = root.folder
        lister.running = true
    }

    function toggle() {
        root.open = !root.open
        if (root.open) {
            scan()
            grid.currentIndex = 0
            grid.forceActiveFocus()
        }
    }

    // Set the wallpaper: the same path the palette and the bar already use.
    Process {
        id: setter
        property string path: ""
        command: ["sh", "-c", "\"$HOME/.local/bin/ronin-wallpaper\" \"$1\"", "ronin-wallpaper", path]
    }

    onFilesChanged: grid.currentIndex = 0

    function choose(path) {
        setter.path = path
        setter.running = true
        root.open = false
    }

    IpcHandler {
        target: "wallpapers"
        function toggle(): void { root.toggle() }
    }

    PanelWindow {
        visible: root.open
        anchors { top: true; bottom: true; left: true; right: true }
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
        exclusiveZone: 0
        color: "transparent"

        // Click outside closes the picker.
        MouseArea {
            anchors.fill: parent
            onClicked: root.open = false
        }

        Rectangle {
            width: Math.min(parent.width - 80, 3 * 220 + 4 * 16)
            height: Math.min(parent.height - 160, grid.contentHeight + 56)
            anchors.centerIn: parent
            radius: Theme.radiusCard
            color: Theme.surface
            border.width: Theme.borderWidth
            border.color: Theme.primary

            // Swallow clicks inside the panel.
            MouseArea { anchors.fill: parent }

            Keys.onEscapePressed: root.open = false

            Text {
                id: title
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.margins: 16
                text: root.files.length > 0 ? "Wallpapers" : "No images in " + (root.folder || "any folder")
                color: Theme.textPrimary
                font.family: Theme.fontUi
                font.pixelSize: Theme.fontTitle
            }

            GridView {
                id: grid
                focus: root.open
                currentIndex: 0
                keyNavigationWraps: true
                highlightFollowsCurrentItem: true
                highlight: Rectangle {
                    width: grid.cellWidth
                    height: grid.cellHeight
                    color: "transparent"
                    border.width: 2
                    border.color: Theme.primary
                    radius: Theme.radiusCard
                }
                Keys.onReturnPressed: if (root.files.length > 0) root.choose(root.files[currentIndex])
                Keys.onEnterPressed: if (root.files.length > 0) root.choose(root.files[currentIndex])
                Keys.onEscapePressed: root.open = false
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: title.bottom
                anchors.bottom: parent.bottom
                anchors.margins: 16
                cellWidth: 220
                cellHeight: 140
                clip: true
                model: root.files

                delegate: Item {
                    required property string modelData
                    width: grid.cellWidth
                    height: grid.cellHeight

                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: 8
                        radius: Theme.radiusCard
                        color: Theme.textMuted
                        clip: true

                        Image {
                            anchors.fill: parent
                            source: "file://" + modelData
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            sourceSize.width: 420
                            sourceSize.height: 280
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.choose(modelData)
                    }
                }
            }
        }
    }
}
