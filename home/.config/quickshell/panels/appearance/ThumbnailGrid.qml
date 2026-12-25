import QtQuick
import Quickshell
import Quickshell.Widgets
import qs
import qs.components

GridView {
    id: grid

    property var entries: []
    property string emptyMessage: ""
    property int imageFit: Image.PreserveAspectCrop

    signal chosen(string key)
    signal endReached

    flow: GridView.FlowTopToBottom
    cellHeight: Math.floor(height / 2)
    cellWidth: Math.floor(cellHeight * 1.6)
    clip: true
    focus: true
    currentIndex: -1

    model: ScriptModel {
        objectProp: "key"
        values: grid.entries
    }

    Keys.onReturnPressed: currentItem?.choose()

    onAtXEndChanged: {
        if (atXEnd && count > 0)
            endReached();
    }

    Label {
        anchors.centerIn: parent
        visible: grid.count === 0
        text: grid.emptyMessage
        color: Theme.muted
        font.pixelSize: 15
    }

    delegate: Item {
        id: thumbnail

        required property var modelData

        function choose() {
            grid.chosen(modelData.key);
        }

        width: grid.cellWidth
        height: grid.cellHeight

        ClippingRectangle {
            anchors {
                fill: parent
                margins: 5
            }
            radius: 16
            color: Theme.raised
            border {
                width: mouse.containsMouse || thumbnail.GridView.isCurrentItem ? 3 : 0
                color: Theme.accent
            }

            Image {
                anchors.fill: parent
                asynchronous: true
                sourceSize.width: 400
                fillMode: grid.imageFit
                source: thumbnail.modelData.image
            }

            Label {
                anchors {
                    right: parent.right
                    bottom: parent.bottom
                    margins: 10
                }
                text: thumbnail.modelData.caption ?? ""
                color: "white"
                style: Text.Outline
                styleColor: "#80000000"
                font {
                    pixelSize: 13
                    bold: true
                }
            }
        }

        MouseArea {
            id: mouse

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: thumbnail.choose()

            onWheel: e => {
                const target = grid.contentX - e.angleDelta.y - e.angleDelta.x;

                grid.contentX = Math.max(0, Math.min(target, grid.contentWidth - grid.width));
            }
        }
    }
}
