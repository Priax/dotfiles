import QtQuick
import qs

Rectangle {
    id: button

    property alias label: labelItem.text
    property alias fontSize: labelItem.font.pixelSize
    property bool filled: false

    signal clicked

    implicitWidth: Math.max(36, labelItem.implicitWidth + 24)
    implicitHeight: 36
    radius: 18
    opacity: enabled ? 1 : 0.35
    color: filled ? Theme.accent : mouse.containsMouse ? Theme.raised : "transparent"

    Label {
        id: labelItem

        anchors.centerIn: parent
        color: button.filled ? Theme.accentText : Theme.accent
        font.pixelSize: 16
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: button.clicked()
    }
}
