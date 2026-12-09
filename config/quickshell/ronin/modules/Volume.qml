import QtQuick
import Quickshell.Services.Pipewire

// Output volume from PipeWire events (no polling).
StatusChip {
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property real volume: sink && sink.audio ? sink.audio.volume : 0
    readonly property bool muted: sink && sink.audio ? sink.audio.muted : false

    icon: muted ? "\u{F0581}" : "\u{F057E}"
    value: muted ? "" : Math.round(volume * 100) + "%"
    tint: muted ? Theme.error : Theme.textPrimary
}
