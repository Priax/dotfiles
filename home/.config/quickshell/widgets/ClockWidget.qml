import QtQuick
import Quickshell
import qs
import qs.components

DesktopWidget {
    id: widget

    readonly property real textScale: Math.min(width / 300, height / 150)

    widgetName: "clock"
    minimumWidth: 200
    minimumHeight: 100

    SystemClock {
        id: clock

        precision: SystemClock.Minutes
    }

    Column {
        anchors.centerIn: parent

        Label {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatTime(clock.date, "HH:mm")
            color: Theme.accent
            font {
                pixelSize: Math.round(68 * widget.textScale)
                bold: true
            }
        }

        Label {
            anchors.horizontalCenter: parent.horizontalCenter
            text: clock.date.toLocaleDateString(Qt.locale(), "dddd d MMMM")
            color: Theme.muted
            font.pixelSize: Math.round(16 * widget.textScale)
        }
    }
}
