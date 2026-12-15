// PAM for the Udaya lock screen, shaped like kscreenlocker's `authenticator`
// so LockScreen.qml works the same in both places:
//   startAuthenticating(), respond(text), busy,
//   promptForSecretChanged(), succeeded(), failed(), errorMessage, infoMessage
// Uses /etc/pam.d/udaya-lock (common-auth: the user's own password).
import QtQuick
import Quickshell.Services.Pam

Item {
    id: auth

    readonly property bool busy: pam.active
    property string errorMessage: ""
    property string infoMessage: ""

    signal promptForSecretChanged()
    signal succeeded()
    signal failed()

    function startAuthenticating() {
        errorMessage = ""
        infoMessage = ""
        pam.start()
    }
    function respond(text) { pam.respond(text) }

    PamContext {
        id: pam
        config: "udaya-lock"
        configDirectory: "/etc/pam.d"
        onPamMessage: {
            if (responseRequired) auth.promptForSecretChanged()
            else if (messageIsError) auth.errorMessage = message
            else if (message) auth.infoMessage = message
        }
        onCompleted: (result) => {
            if (result === PamResult.Success) auth.succeeded()
            else auth.failed()
        }
        onError: (error) => auth.failed()
    }
}
