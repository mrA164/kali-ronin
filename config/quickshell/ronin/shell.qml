// kali-ronin top bar.
// Left: niri workspace dots. Center: date and time.
// Right: volume, brightness, bluetooth, wifi, battery, input language.
// Data comes from events (niri event-stream, Quickshell services), no polling
// timers except the clock.

import QtQuick
import Quickshell
import Quickshell.Wayland
import "modules"

ShellRoot {
    // Keeps Theme in sync with the generated palette.
    PaletteFile { }

    // Wallpaper on the background layer, one per output.
    Wallpaper { }

    // Notification daemon (org.freedesktop.Notifications).
    Notifications { id: notifications }

    // Pop-up cards for new notifications.
    Toasts { source: notifications }

    // Application launcher (toggle over IPC).
    Launcher { id: launcher }

    // Screen lock (ext-session-lock, password through PAM).
    Lock { id: lock }

    // Power menu (Mod+Escape).
    PowerMenu { id: power }

    // Volume on-screen display.
    VolumeOsd { }
    BrightnessOsd { }

    // Wallpaper picker (Mod+W).
    WallpaperPicker { id: wallpapers }

    // Control Center (Mod+C).
    ControlCenter { id: center; notifications: notifications }

    // Notification history list (Mod+N).
    NotificationHistory { id: history; notifications: notifications }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            required property var modelData
            screen: modelData

            anchors {
                top: true
                left: true
                right: true
            }
            implicitHeight: Theme.barHeight
            color: "transparent"
            exclusiveZone: implicitHeight

            Rectangle {
                anchors.fill: parent
                color: Theme.surface

                Item {
                    anchors.fill: parent
                    anchors.leftMargin: Theme.barPadding
                    anchors.rightMargin: Theme.barPadding

                    WorkspaceDots {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        output: modelData.name
                    }

                    Clock {
                        anchors.centerIn: parent
                    }

                    Row {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: Theme.barSpacing

                        Volume { }
                        Brightness { }
                        Bluetooth { }
                        Wifi { }
                        Battery { }
                        PentestStatus { }
                        NotificationBell { count: notifications.count; onClear: notifications.clearAll }
                        InputLanguage { }
                    }
                }
            }
        }
    }
}
