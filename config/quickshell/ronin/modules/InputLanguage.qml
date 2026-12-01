import QtQuick
import Quickshell.Io

// Current keyboard layout. niri reports the layout index on
// KeyboardLayoutSwitched, and the names come from `keyboard-layouts`.
// The names are read once at start and again when the layouts change.
Text {
    id: root
    property var names: []
    property int current: 0

    text: names.length > 0 ? shortName(names[current]) : ""
    color: Theme.textPrimary
    font.family: Theme.fontMono
    font.pixelSize: Theme.fontSize

    function shortName(xkb) {
        // "English (US)" -> "EN", "Russian" -> "RU". Keep it short for the bar.
        const map = { "English (US)": "EN", "Russian": "RU" }
        return map[xkb] || xkb.substring(0, 2).toUpperCase()
    }

    Process {
        id: layouts
        command: ["niri", "msg", "--json", "keyboard-layouts"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse(text)
                    root.names = data.names
                    root.current = data.current_idx
                } catch (e) {
                    console.warn("keyboard-layouts parse failed:", e)
                }
            }
        }
    }

    Process {
        id: stream
        command: ["niri", "msg", "--json", "event-stream"]
        running: true
        stdout: SplitParser {
            onRead: line => {
                try {
                    const ev = JSON.parse(line)
                    if (ev.KeyboardLayoutSwitched) root.current = ev.KeyboardLayoutSwitched.idx
                } catch (e) { }
            }
        }
    }
}
