import QtQuick
import QtQuick.Window
import qs
import "snapping.mjs" as Snapping

Item {
    id: grid

    readonly property int margin: 40
    readonly property int cell: 40

    property bool held: false
    property bool guidesVisible: false
    property bool centeredX: false
    property bool centeredY: false
    property var neighborGuides: []

    signal textFieldClicked

    function neighborsOf(widget) {
        return children.filter(child => child.widgetName && child.visible && child !== widget);
    }

    function spansX(widget) {
        return neighborsOf(widget).map(item => ({ item, start: item.x, end: item.x + item.width }));
    }

    function spansY(widget) {
        return neighborsOf(widget).map(item => ({ item, start: item.y, end: item.y + item.height }));
    }

    function snapPosition(widget, x, y) {
        const horizontal = Snapping.snapStart(x, widget.width, width, margin, spansX(widget));
        const vertical = Snapping.snapStart(y, widget.height, height, margin, spansY(widget));

        showGuides(horizontal, vertical);
        centeredX = horizontal.guides.some(guide => guide.center);
        centeredY = vertical.guides.some(guide => guide.center);

        return { x: horizontal.start, y: vertical.start };
    }

    function snapResize(widget, frame, sideX, sideY, moved) {
        const minimumX = widget.minimumWidth;
        const minimumY = widget.minimumHeight;
        const besideX = spansX(widget);
        const besideY = spansY(widget);
        const horizontal = Snapping.snapResize(sideX, frame.x, frame.width, minimumX, moved.x, width, margin, besideX);
        const vertical = Snapping.snapResize(sideY, frame.y, frame.height, minimumY, moved.y, height, margin, besideY);
        const resized = { x: horizontal.start, y: vertical.start };

        if (sideX)
            resized.width = horizontal.length;
        if (sideY)
            resized.height = vertical.length;

        showGuides(horizontal, vertical);
        centeredX = false;
        centeredY = false;

        return resized;
    }

    function showGuides(horizontal, vertical) {
        const upright = horizontal.guides.filter(guide => guide.neighbor).map(guide => {
            const item = guide.neighbor.item;
            const start = Math.min(vertical.start, item.y);
            const end = Math.max(vertical.start + vertical.length, item.y + item.height);

            return { upright: true, at: guide.edge, start, end };
        });
        const flat = vertical.guides.filter(guide => guide.neighbor).map(guide => {
            const item = guide.neighbor.item;
            const start = Math.min(horizontal.start, item.x);
            const end = Math.max(horizontal.start + horizontal.length, item.x + item.width);

            return { upright: false, at: guide.edge, start, end };
        });

        neighborGuides = [...upright, ...flat];
        guidesVisible = true;
    }

    component CenterAxis: Item {
        id: axis

        property bool upright: false
        property bool highlighted: false

        Rectangle {
            anchors.centerIn: parent
            width: axis.upright ? 1 : parent.width
            height: axis.upright ? parent.height : 1
            color: "white"
            opacity: 0.35
        }

        Rectangle {
            anchors.centerIn: parent
            width: axis.upright ? 2 : parent.width
            height: axis.upright ? parent.height : 2
            opacity: axis.highlighted ? 0.9 : 0

            gradient: Gradient {
                orientation: axis.upright ? Gradient.Vertical : Gradient.Horizontal

                GradientStop {
                    position: 0
                    color: "transparent"
                }
                GradientStop {
                    position: 0.35
                    color: Theme.raised
                }
                GradientStop {
                    position: 0.65
                    color: Theme.raised
                }
                GradientStop {
                    position: 1
                    color: "transparent"
                }
            }

            Behavior on opacity {
                NumberAnimation {
                    duration: 180
                }
            }
        }
    }

    Item {
        anchors.fill: parent
        opacity: grid.guidesVisible ? 1 : 0
        visible: opacity > 0

        Behavior on opacity {
            NumberAnimation {
                duration: grid.guidesVisible ? 150 : 450
                easing.type: Easing.OutCubic
            }
        }

        Rectangle {
            anchors.fill: parent
            color: "black"
            opacity: 0.42
        }

        Canvas {
            anchors.fill: parent

            onVisibleChanged: {
                if (visible)
                    requestPaint();
            }

            onPaint: {
                const context = getContext("2d");
                const pixel = 1 / Screen.devicePixelRatio;

                context.reset();
                context.fillStyle = Qt.rgba(1, 1, 1, 0.16);

                for (let x = grid.margin; x < width; x += grid.cell)
                    context.fillRect(x, 0, pixel, height);
                for (let y = grid.margin; y < height; y += grid.cell)
                    context.fillRect(0, y, width, pixel);

                context.fillStyle = Qt.rgba(1, 1, 1, 0.8);

                for (let x = grid.margin; x < width; x += grid.cell) {
                    for (let y = grid.margin; y < height; y += grid.cell) {
                        context.fillRect(x - 3 * pixel, y, 7 * pixel, pixel);
                        context.fillRect(x, y - 3 * pixel, pixel, 7 * pixel);
                    }
                }
            }
        }

        CenterAxis {
            anchors.fill: parent
            upright: true
            highlighted: grid.centeredX
        }

        CenterAxis {
            anchors.fill: parent
            highlighted: grid.centeredY
        }

        Repeater {
            model: grid.neighborGuides

            Rectangle {
                id: guide

                required property var modelData
                readonly property bool upright: modelData.upright
                readonly property int overshoot: 24
                readonly property real length: modelData.end - modelData.start + overshoot * 2
                readonly property real fade: overshoot / length

                x: upright ? modelData.at - 1 : modelData.start - overshoot
                y: upright ? modelData.start - overshoot : modelData.at - 1
                width: upright ? 2 : length
                height: upright ? length : 2

                gradient: Gradient {
                    orientation: guide.upright ? Gradient.Vertical : Gradient.Horizontal

                    GradientStop {
                        position: 0
                        color: "transparent"
                    }
                    GradientStop {
                        position: guide.fade
                        color: Theme.raised
                    }
                    GradientStop {
                        position: 1 - guide.fade
                        color: Theme.raised
                    }
                    GradientStop {
                        position: 1
                        color: "transparent"
                    }
                }
            }
        }
    }
}
