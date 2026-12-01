import QtQuick
import Quickshell
import Quickshell.Io

// Watches the palette file and pushes its roles into Theme.
// Reloads on file change (inotify), no polling.
Item {
    id: root
    visible: false

    readonly property string path: Quickshell.env("XDG_STATE_HOME")
        ? Quickshell.env("XDG_STATE_HOME") + "/ronin/palette.json"
        : Quickshell.env("HOME") + "/.local/state/ronin/palette.json"

    FileView {
        id: file
        path: root.path
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.apply()
        onLoadFailed: Theme.roles = ({})
    }

    function apply() {
        try {
            Theme.roles = JSON.parse(file.text()).roles || ({})
        } catch (e) {
            Theme.roles = ({})
        }
    }
}
