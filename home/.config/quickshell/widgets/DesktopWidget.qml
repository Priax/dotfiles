import QtQuick
import qs
import qs.components

Rectangle {
    id: widget

    required property string widgetName

    property real startX
    property real startY
    property real defaultWidth: 300
    property real defaultHeight: 150
    property real minimumWidth: 160
    property real minimumHeight: 80

    property var draggedPosition: null
    property var resizedFrame: null
    readonly property bool beingArranged: draggedPosition !== null || resizedFrame !== null

    readonly property var savedPosition: Desktop.saved.positions[widgetName]
    readonly property var position: draggedPosition ?? resizedFrame ?? savedPosition ?? Qt.point(startX, startY)
    readonly property var size: Object.assign({}, Desktop.saved.sizes[widgetName], resizedFrame)
    readonly property real wantedWidth: Math.min(size.width ?? defaultWidth, parent.width)
    readonly property real wantedHeight: Math.min(size.height ?? defaultHeight, parent.height)

    x: Math.max(0, Math.min(position.x, parent.width - wantedWidth))
    y: Math.max(0, Math.min(position.y, parent.height - wantedHeight))
    z: beingArranged ? 1 : 0
    width: wantedWidth
    height: wantedHeight
    visible: Desktop.saved.widgets.includes(widgetName)
    radius: 24
    color: beingArranged ? Theme.background : Theme.panel

    component SnapAnimation: NumberAnimation {
        duration: 80
        easing.type: Easing.OutCubic
    }

    Behavior on x {
        enabled: widget.beingArranged

        SnapAnimation {}
    }

    Behavior on y {
        enabled: widget.beingArranged

        SnapAnimation {}
    }

    Behavior on width {
        enabled: widget.beingArranged

        SnapAnimation {}
    }

    Behavior on height {
        enabled: widget.beingArranged

        SnapAnimation {}
    }

    Behavior on color {
        ColorAnimation {
            duration: 150
        }
    }

    MouseArea {
        property point pressPoint
        property point origin

        anchors.fill: parent
        z: 1
        visible: Desktop.arranging
        cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor

        onPressed: e => {
            pressPoint = mapToItem(widget.parent, e.x, e.y);
            origin = Qt.point(widget.x, widget.y);
        }

        onPositionChanged: e => {
            const point = mapToItem(widget.parent, e.x, e.y);
            const movedX = point.x - pressPoint.x;
            const movedY = point.y - pressPoint.y;

            if (widget.draggedPosition || Math.hypot(movedX, movedY) > 4)
                widget.draggedPosition = widget.parent.snapPosition(widget, origin.x + movedX, origin.y + movedY);
        }

        onPressedChanged: {
            widget.parent.held = pressed;

            if (pressed || !widget.draggedPosition)
                return;

            widget.parent.guidesVisible = false;
            Desktop.saveWidgetPosition(widget.widgetName, widget.draggedPosition.x, widget.draggedPosition.y);
            widget.draggedPosition = null;
        }
    }

    Repeater {
        model: [
            {
                sideX: -1,
                sideY: 0
            },
            {
                sideX: 1,
                sideY: 0
            },
            { sideX: 0, sideY: -1 },
            {
                sideX: 0,
                sideY: 1
            },
            {
                sideX: 1,
                sideY: 1
            }
        ]

        Item {
            id: handle

            required property var modelData
            readonly property int sideX: modelData.sideX
            readonly property int sideY: modelData.sideY
            readonly property bool corner: sideX !== 0 && sideY !== 0
            readonly property int inset: corner ? 8 : 0

            x: widget.width * (sideX + 1) / 2 - width / 2 - inset
            y: widget.height * (sideY + 1) / 2 - height / 2 - inset
            z: 1
            width: 26
            height: 26
            opacity: Desktop.arranging && !widget.draggedPosition ? 1 : 0
            visible: opacity > 0

            Behavior on opacity {
                NumberAnimation {
                    duration: 120
                }
            }

            HandleDot {
                anchors.centerIn: parent
                width: handle.corner ? 26 : 16
                icon: handle.corner ? Icons.resize : ""
            }

            MouseArea {
                property point pressPoint
                property rect startFrame

                anchors.fill: parent
                preventStealing: true
                cursorShape: {
                    if (handle.corner)
                        return Qt.SizeFDiagCursor;
                    return handle.sideX ? Qt.SizeHorCursor : Qt.SizeVerCursor;
                }

                onPressed: e => {
                    pressPoint = mapToItem(widget.parent, e.x, e.y);
                    startFrame = Qt.rect(widget.x, widget.y, widget.width, widget.height);
                }

                onPositionChanged: e => {
                    const point = mapToItem(widget.parent, e.x, e.y);
                    const moved = Qt.point(point.x - pressPoint.x, point.y - pressPoint.y);

                    if (!widget.resizedFrame && Math.hypot(moved.x, moved.y) <= 4)
                        return;

                    widget.resizedFrame = widget.parent.snapResize(widget, startFrame, handle.sideX, handle.sideY, moved);
                }

                onPressedChanged: {
                    widget.parent.held = pressed;

                    if (pressed || !widget.resizedFrame)
                        return;

                    const frame = widget.resizedFrame;
                    const size = widget.size;

                    widget.parent.guidesVisible = false;
                    Desktop.saveWidgetPosition(widget.widgetName, frame.x, frame.y);
                    Desktop.saveWidgetSize(widget.widgetName, size.width, size.height);
                    widget.resizedFrame = null;
                }

                onDoubleClicked: Desktop.resetWidgetSize(widget.widgetName)
            }
        }
    }
}
