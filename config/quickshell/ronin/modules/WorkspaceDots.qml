import QtQuick
import Quickshell
import Quickshell.Io

// One dot per niri workspace on this output. Active dot uses the primary
// color; occupied dots are filled, empty dots are outlined.
// Updates come from `niri msg --json event-stream`, no polling.
Row {
    id: root
    property string output: ""
    property var workspaces: []
    spacing: 6

    Process {
        id: stream
        command: ["niri", "msg", "--json", "event-stream"]
        running: true
        stdout: SplitParser {
            onRead: line => root.handleEvent(line)
        }
    }

    Process {
        id: initial
        command: ["niri", "msg", "--json", "workspaces"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: root.setWorkspaces(text)
        }
    }

    function setWorkspaces(json) {
        try {
            const all = JSON.parse(json)
            root.workspaces = all.filter(w => w.output === root.output)
                                 .sort((a, b) => a.idx - b.idx)
        } catch (e) {
            console.warn("workspaces parse failed:", e)
        }
    }

    function handleEvent(line) {
        let ev
        try {
            ev = JSON.parse(line)
        } catch (e) {
            return
        }
        // Events that change which workspaces exist, are active, or are occupied.
        if (ev.WorkspacesChanged || ev.WorkspaceActivated || ev.WindowOpenedOrChanged
            || ev.WindowClosed || ev.WindowsChanged) {
            initial.running = true
        }
    }

    Repeater {
        model: root.workspaces
        delegate: Rectangle {
            required property var modelData
            width: 8
            height: 8
            radius: 4
            color: modelData.is_active ? Theme.primary
                 : (modelData.active_window_id !== null ? Theme.textMuted : "transparent")
            border.width: modelData.is_active ? 0 : 1
            border.color: Theme.textMuted
        }
    }
}
