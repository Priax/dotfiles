import QtQuick
import QtQuick.Layouts
import Quickshell
import qs
import qs.components
import qs.services

Item {
    id: form

    required property WallhavenClient client
    readonly property bool connected: client.account !== null
    readonly property string connectedText: "Les recherches suivent les réglages de contenu du compte."
    readonly property string disconnectedText: "Favoris, et le contenu selon les réglages du compte."

    signal finished

    function submit() {
        if (keyField.text.trim())
            client.connect(usernameField.text.trim(), keyField.text.trim());
    }

    Connections {
        target: form.client

        function onAccountChanged() {
            keyField.text = "";

            if (form.connected)
                form.finished();
        }
    }

    ColumnLayout {
        anchors.centerIn: parent
        width: 460
        spacing: 10

        Label {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            text: form.connected ? form.connectedText : form.disconnectedText
        }

        InputField {
            id: usernameField

            Layout.fillWidth: true
            visible: !form.connected
            placeholder: "Pseudo"
            onAccepted: keyField.input.forceActiveFocus()
            onEscaped: form.finished()
        }

        InputField {
            id: keyField

            Layout.fillWidth: true
            visible: !form.connected
            placeholder: "Clef API"
            echoMode: TextInput.Password
            onAccepted: form.submit()
            onEscaped: form.finished()
        }

        RowLayout {
            Layout.alignment: Qt.AlignHCenter

            PillButton {
                visible: !form.connected
                label: "Où trouver la clef"
                onClicked: {
                    Quickshell.execDetached(["xdg-open", "https://wallhaven.cc/settings/account"]);
                    Desktop.appearanceOpen = false;
                }
            }

            PillButton {
                visible: !form.connected
                label: "Se connecter"
                filled: true
                onClicked: form.submit()
            }

            PillButton {
                visible: form.connected
                label: "Se déconnecter"
                filled: true
                onClicked: form.client.disconnect()
            }
        }

        Label {
            Layout.alignment: Qt.AlignHCenter
            visible: text !== ""
            text: form.client.accountMessage
            color: Theme.muted
        }
    }
}
