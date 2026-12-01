import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// Draws the current wallpaper on the background layer of each output.
// The path comes from ~/.local/state/ronin/wallpaper (written by ronin-wallpaper).
// The file is watched, so changing the wallpaper needs no restart.
Item {
    id: root
    visible: false

    readonly property string stateFile: (Quickshell.env("XDG_STATE_HOME")
        ? Quickshell.env("XDG_STATE_HOME") : Quickshell.env("HOME") + "/.local/state")
        + "/ronin/wallpaper"
    property string source: ""

    FileView {
        id: pathFile
        path: root.stateFile
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.source = "file://" + pathFile.text().trim()
        onLoadFailed: root.source = ""
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            required property var modelData
            screen: modelData
            anchors { top: true; bottom: true; left: true; right: true }
            WlrLayershell.layer: WlrLayer.Background
            exclusiveZone: 0
            color: Theme.surface

            Image {
                anchors.fill: parent
                source: root.source
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: false
                visible: root.source !== ""
            }
        }
    }
}
