import QtQuick
import Quickshell
import Quickshell.Services.Notifications

// Notification daemon. Owns org.freedesktop.Notifications and keeps a history
// of tracked notifications for the bar. Events drive it (D-Bus), no polling.
//
// Each incoming notification is tracked, so it appears in trackedNotifications
// until the user clears it. Critical notifications stay until dismissed; the
// rest expire after their own timeout.
QtObject {
    id: root

    // Emitted for every new notification, so toasts can show it.
    signal arrived(var n)

    // Count shown on the bell. Updated when the tracked list changes.
    readonly property int count: server.trackedNotifications.values.length

    readonly property NotificationServer server: NotificationServer {
        keepOnReload: true
        actionsSupported: true
        bodyMarkupSupported: true
        imageSupported: true
        persistenceSupported: true
        onNotification: n => {
            // Keep it in the history. Expiry is handled by the server.
            n.tracked = true
            root.arrived(n)
        }
    }

    // Tracked notifications, newest first.
    readonly property var history: {
        const items = server.trackedNotifications.values.slice()
        return items.reverse()
    }

    // Close one notification and remove it from the history.
    function dismissOne(n) {
        if (n) n.dismiss()
    }

    function clearAll() {
        const items = server.trackedNotifications.values.slice()
        for (let i = 0; i < items.length; i++) items[i].dismiss()
    }
}
