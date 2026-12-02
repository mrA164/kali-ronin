import QtQuick
import Quickshell
import Quickshell.Io

// Dots for the named workspaces web, pentest, misc on this output, left to right
// in that order. Unnamed (dynamic) workspaces are not shown.
// Active: primary color. Named workspace with windows: filled. Empty: outline.
// Click a dot to switch to that workspace.
// Updates come from `niri msg --json event-stream`, no polling.
Row {
    id: root
    property string output: ""
    property var workspaces: []
    property var names: ["web", "pentest", "misc"]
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

    // Runs `niri msg action focus-workspace <name>` for a click.
    Process {
        id: focusProc
        property string target: ""
        command: ["niri", "msg", "action", "focus-workspace", target]
    }

    function setWorkspaces(json) {
        try {
            const all = JSON.parse(json)
            // Keep only the named workspaces on this output, ordered by name.
            const named = all.filter(w => w.output === root.output
                                       && root.names.indexOf(w.name) !== -1)
            named.sort((a, b) => root.names.indexOf(a.name) - root.names.indexOf(b.name))
            root.workspaces = named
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

    function focus(name) {
        focusProc.target = name
        focusProc.running = true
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

            MouseArea {
                anchors.fill: parent
                anchors.margins: -4
                cursorShape: Qt.PointingHandCursor
                onClicked: root.focus(modelData.name)
            }
        }
    }
}
