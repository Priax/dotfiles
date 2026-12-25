import QtQuick
import qs

Rectangle {
    property alias icon: iconItem.text
    property alias iconRotation: iconItem.rotation

    width: 26
    height: width
    radius: width / 2
    color: Theme.accent
    border {
        width: 2
        color: "white"
    }

    Label {
        id: iconItem

        anchors.centerIn: parent
        color: Theme.accentText
    }
}
