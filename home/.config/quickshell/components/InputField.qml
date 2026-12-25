import QtQuick
import qs

Rectangle {
    id: field

    property alias text: textInput.text
    property alias echoMode: textInput.echoMode
    property alias placeholder: placeholderItem.text
    readonly property alias input: textInput

    signal accepted
    signal escaped
    signal tapped

    implicitHeight: 38
    radius: height / 2
    color: Theme.raised

    TextInput {
        id: textInput

        anchors {
            fill: parent
            leftMargin: 16
            rightMargin: 16
        }
        verticalAlignment: TextInput.AlignVCenter
        clip: true
        selectByMouse: true
        color: Theme.text
        font {
            family: Theme.fontFamily
            pixelSize: 14
        }

        onAccepted: field.accepted()
        Keys.onEscapePressed: field.escaped()

        TapHandler {
            onTapped: field.tapped()
        }

        Label {
            id: placeholderItem

            anchors.verticalCenter: parent.verticalCenter
            visible: !textInput.text && !textInput.preeditText
            color: Theme.muted
        }
    }
}
