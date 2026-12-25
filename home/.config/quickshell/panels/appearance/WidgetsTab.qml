import QtQuick
import QtQuick.Layouts
import qs
import qs.components

RowLayout {
    id: tab

    property Component toolbar: null

    spacing: 10

    Repeater {
        model: Desktop.widgetCatalog

        Rectangle {
            id: card

            required property var modelData
            readonly property bool shown: Desktop.saved.widgets.includes(modelData.name)
            readonly property color ink: shown ? Theme.accentText : Theme.text

            Layout.fillWidth: true
            Layout.preferredWidth: 1
            Layout.preferredHeight: 200
            radius: 20
            color: shown ? Theme.accent : Theme.raised
            border {
                width: mouse.containsMouse ? 3 : 0
                color: Qt.alpha(Theme.accent, 0.5)
            }

            Column {
                anchors.centerIn: parent
                spacing: 8

                Label {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: card.modelData.icon
                    color: card.ink
                    font.pixelSize: 44
                }

                Label {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: card.modelData.title
                    color: card.ink
                    font.pixelSize: 16
                }

                Label {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: card.shown ? "Clic: retirer" : "Clic: ajouter"
                    color: card.ink
                    font.pixelSize: 12
                }
            }

            MouseArea {
                id: mouse

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Desktop.toggleWidget(card.modelData.name)
            }
        }
    }
}
