import QtQuick
import Quickshell.Services.Pipewire

// Output volume from PipeWire events (no polling).
Text {
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property real volume: sink && sink.audio ? sink.audio.volume : 0
    readonly property bool muted: sink && sink.audio ? sink.audio.muted : false

    text: muted ? "vol: mute" : "vol: " + Math.round(volume * 100) + "%"
    color: muted ? Theme.error : Theme.textPrimary
    font.family: Theme.fontMono
    font.pixelSize: Theme.fontSize
}
