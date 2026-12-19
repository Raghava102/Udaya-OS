// The lock screen's fingerprint check, next to the password box.
// Runs while the screen is locked and the user switched it on
// (Settings > Safety: ~/.config/udaya/fingerprint). Uses /etc/pam.d/udaya-fingerprint.
import QtQuick
import Quickshell.Services.Pam

Item {
    id: fa
    property bool active: false        // the screen is locked
    property bool enabled_: false      // the user saved a finger
    property string hint: ""
    signal succeeded()

    readonly property bool running: pam.active
    onActiveChanged: kick()
    onEnabled_Changed: kick()
    function kick() {
        if (active && enabled_ && !pam.active) retry.restart()
        if (!active && pam.active) pam.abort()
    }
    Timer { id: retry; interval: 1500; onTriggered: if (fa.active && fa.enabled_ && !pam.active) pam.start() }

    PamContext {
        id: pam
        config: "udaya-fingerprint"
        configDirectory: "/etc/pam.d"
        onPamMessage: if (!responseRequired && message) fa.hint = message
        onCompleted: (result) => {
            if (result === PamResult.Success) { fa.hint = ""; fa.succeeded() }
            else fa.kick()            // wrong finger or timed out: listen again
        }
        onError: (error) => fa.kick()
    }
}
