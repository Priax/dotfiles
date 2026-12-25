import QtQuick
import qs

Rectangle {
    id: bar

    property real value

    implicitHeight: 8
    radius: height / 2
    color: Theme.raised

    Rectangle {
        width: bar.width * Math.max(0, Math.min(bar.value, 1))
        height: bar.height
        radius: bar.radius
        color: Theme.accent
    }
}
