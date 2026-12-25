import QtQuick
import QtQuick.Layouts
import qs

Rectangle {
    id: tile

    property string icon
    property string title
    property string detail
    property bool active: false
    property bool hasSettings: false
    readonly property color ink: active ? Theme.accentText : Theme.text

    signal clicked
    signal settingsClicked

    Layout.fillWidth: true
    Layout.preferredWidth: 1
    implicitHeight: 54
    radius: 18
    opacity: enabled ? 1 : 0.4
    color: active ? Theme.accent : Theme.raised
    border {
        width: mouse.containsMouse ? 2 : 0
        color: Qt.alpha(Theme.accent, 0.5)
    }

    Behavior on color {
        ColorAnimation {
            duration: 150
        }
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: tile.clicked()
    }

    RowLayout {
        anchors {
            fill: parent
            leftMargin: 14
            rightMargin: tile.hasSettings ? 4 : 12
        }
        spacing: 10

        Label {
            text: tile.icon
            color: tile.active ? tile.ink : Theme.accent
            font.pixelSize: 20
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            Label {
                Layout.fillWidth: true
                text: tile.title
                elide: Text.ElideRight
                color: tile.ink
                font {
                    pixelSize: 13
                    bold: true
                }
            }

            Label {
                Layout.fillWidth: true
                visible: text !== ""
                text: tile.detail
                elide: Text.ElideRight
                color: tile.ink
                opacity: 0.8
                font.pixelSize: 11
            }
        }

        Label {
            Layout.fillHeight: true
            Layout.preferredWidth: 32
            visible: tile.hasSettings
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            text: Icons.next
            color: tile.ink
            font.pixelSize: 20

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: tile.settingsClicked()
            }
        }
    }
}
