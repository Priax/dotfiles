import QtQuick
import QtQuick.Layouts
import qs

RowLayout {
    id: slider

    property alias icon: button.label
    property real value

    signal moved(real value)
    signal iconClicked

    spacing: 6

    PillButton {
        id: button

        onClicked: slider.iconClicked()
    }

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: 24
        radius: 12
        color: Theme.raised

        Rectangle {
            width: Math.max(parent.height, parent.width * Math.min(1, slider.value))
            height: parent.height
            radius: 12
            color: Theme.accent
        }

        MouseArea {
            function moveTo(value) {
                slider.moved(Math.max(0, Math.min(value, 1)));
            }

            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            preventStealing: true

            onPressed: e => moveTo(e.x / width)
            onPositionChanged: e => moveTo(e.x / width)
            onWheel: e => moveTo(slider.value + Math.sign(e.angleDelta.y) * 0.05)
        }
    }

    Label {
        Layout.preferredWidth: 44
        horizontalAlignment: Text.AlignRight
        text: Math.round(slider.value * 100) + "%"
        font.pixelSize: 13
    }
}
