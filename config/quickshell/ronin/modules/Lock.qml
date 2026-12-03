import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pam

// Screen lock on ext-session-lock (WlSessionLock). The password is checked by
// PAM through the ronin-lock service (config/pam/ronin-lock, installed to
// /etc/pam.d). Nothing is stored; the password is passed to PAM and cleared.
//
// Lock with `qs -c ronin ipc call lock lock` (bound in niri to Super+L).
// The lock stays until PAM accepts the password. Escape clears the field.
Item {
    id: root
    visible: false

    property string user: Quickshell.env("USER")
    property string password: ""
    property string status: ""
    property bool busy: false

    // Lock on the compositor. Surface per output is created by the lock itself.
    WlSessionLock {
        id: session
        locked: false

        // One lock surface per output, built from this component.
        surface: Component {
            WlSessionLockSurface {
                    Rectangle {
                    anchors.fill: parent
                    color: Theme.surface

                    Column {
                        anchors.centerIn: parent
                        spacing: 16
                        width: 320

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: Qt.formatDateTime(new Date(), "HH:mm")
                            color: Theme.textPrimary
                            font.family: Theme.fontMono
                            font.pixelSize: Theme.fontSize * 4
                        }

                        TextInput {
                            id: field
                            width: parent.width
                            height: 40
                            echoMode: TextInput.Password
                            focus: session.locked
                            color: Theme.textPrimary
                            font.family: Theme.fontMono
                            font.pixelSize: Theme.fontSize + 2
                            horizontalAlignment: TextInput.AlignHCenter
                            onAccepted: root.submit(text)
                            Keys.onEscapePressed: text = ""

                            Rectangle {
                                anchors.fill: parent
                                anchors.margins: -6
                                z: -1
                                radius: Theme.radius
                                color: "transparent"
                                border.width: 1
                                border.color: Theme.primary
                            }
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: root.busy ? "checking..." : root.status
                            color: root.status !== "" ? Theme.error : Theme.textMuted
                            font.family: Theme.fontUi
                            font.pixelSize: Theme.fontSize
                        }
                    }
                }

            }
        }
    }

    PamContext {
        id: pam
        config: "ronin-lock"
        user: root.user

        // PAM asks for the password; answer with the typed text.
        onPamMessage: {
            if (responseRequired) {
                respond(root.password)
                root.password = ""
            }
        }

        onCompleted: result => {
            root.busy = false
            if (result === PamResult.Success) {
                session.locked = false
                field.text = ""
                root.status = ""
            } else {
                root.status = "wrong password"
                field.text = ""
            }
        }
    }

    function submit(text) {
        if (busy || text === "") return
        busy = true
        root.password = text
        pam.start()
    }

    function lock() {
        status = ""
        session.locked = true
    }

    IpcHandler {
        target: "lock"
        function lock(): void { root.lock() }
    }
}
