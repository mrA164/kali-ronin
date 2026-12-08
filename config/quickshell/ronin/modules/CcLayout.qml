import QtQuick
import Quickshell
import Quickshell.Io

// Control Center layout: which blocks are shown and in what order.
// Stored as JSON in $XDG_CONFIG_HOME/ronin/controlcenter.json (created on the
// first change). With no file, the defaults below apply. A missing or broken
// file never breaks the panel: it falls back to the defaults.
Item {
    id: root
    visible: false

    // Every block the Control Center knows. Adding one here is the only step
    // needed to offer it in the layout.
    readonly property var catalogue: [
        { id: "wifi", label: "Wi-Fi" },
        { id: "bluetooth", label: "Bluetooth" },
        { id: "volume", label: "Volume" },
        { id: "power", label: "Power menu" },
        { id: "notifications", label: "Notifications" }
    ]

    readonly property var defaults: [
        { id: "wifi", enabled: true },
        { id: "bluetooth", enabled: true },
        { id: "volume", enabled: true },
        { id: "power", enabled: true },
        { id: "notifications", enabled: true }
    ]

    readonly property string path: (Quickshell.env("XDG_CONFIG_HOME")
        ? Quickshell.env("XDG_CONFIG_HOME") : Quickshell.env("HOME") + "/.config")
        + "/ronin/controlcenter.json"

    // Current layout: an array of { id, enabled }, in display order.
    property var blocks: defaults

    // Blocks to show, in order.
    readonly property var shown: blocks.filter(b => b.enabled)

    function labelFor(id) {
        for (let i = 0; i < catalogue.length; i++) {
            if (catalogue[i].id === id) return catalogue[i].label
        }
        return id
    }

    // Keep only known ids, each once, and add any missing known block at the
    // end (so a new release can add a block to an old file).
    function normalise(list) {
        const known = {}
        for (let i = 0; i < catalogue.length; i++) known[catalogue[i].id] = true
        const seen = {}
        const out = []
        for (let i = 0; i < list.length; i++) {
            const b = list[i]
            if (!b || !known[b.id] || seen[b.id]) continue
            seen[b.id] = true
            out.push({ id: b.id, enabled: b.enabled !== false })
        }
        for (let i = 0; i < catalogue.length; i++) {
            if (!seen[catalogue[i].id]) out.push({ id: catalogue[i].id, enabled: true })
        }
        return out
    }

    function parse(text) {
        try {
            const data = JSON.parse(text)
            if (Array.isArray(data.blocks)) return normalise(data.blocks)
        } catch (e) {
            console.warn("controlcenter.json unreadable, using defaults:", e)
        }
        return defaults
    }

    // Quickshell's Process has no stdin write here, so the body goes in as
    // base64 on the command line and is decoded by the shell.
    function save() {
        const body = JSON.stringify({ blocks: blocks }, null, 2) + "\n"
        writer.command = ["sh", "-c",
            "mkdir -p \"$(dirname \"$2\")\" && printf '%s' \"$1\" | base64 -d > \"$2.tmp\" && mv -f \"$2.tmp\" \"$2\"",
            "ronin-cc", Qt.btoa(unescape(encodeURIComponent(body))), root.path]
        writer.running = true
    }

    function move(index, delta) {
        const list = blocks.slice()
        const target = index + delta
        if (target < 0 || target >= list.length) return
        const tmp = list[index]
        list[index] = list[target]
        list[target] = tmp
        blocks = list
        save()
    }

    function setEnabled(index, on) {
        const list = blocks.slice()
        list[index] = { id: list[index].id, enabled: on }
        blocks = list
        save()
    }

    function reset() {
        blocks = defaults
        save()
    }

    FileView {
        id: file
        path: root.path
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.blocks = root.parse(file.text())
        onLoadFailed: root.blocks = root.defaults
    }

    // Writes the layout atomically: temp file, then rename.
    Process {
        id: writer
    }
}
