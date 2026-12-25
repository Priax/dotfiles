import QtQuick
import QtQuick.Effects
import Quickshell
import qs
import qs.components

Item {
    id: sticker

    required property var modelData
    readonly property string path: modelData.path

    property real centerX: modelData.x
    property real centerY: modelData.y
    property real size: modelData.size
    property real angle: modelData.angle

    readonly property int outlineMargin: 20
    readonly property real pixelRatio: QsWindow.window?.devicePixelRatio ?? 1
    readonly property var image: imageLoader.item
    readonly property real aspectRatio: image?.implicitHeight > 0 ? image.implicitWidth / image.implicitHeight : 1
    readonly property bool grabbed: hover.hovered || resizeDrag.active || moveDrag.active

    function save() {
        const others = Desktop.saved.stickers.filter(other => other.id !== modelData.id);
        const updated = {
            id: modelData.id,
            path,
            x: Math.round(centerX),
            y: Math.round(centerY),
            size: Math.round(size),
            angle: Math.round(angle)
        };

        Desktop.saved.stickers = [...others, updated];
    }

    function remove() {
        Desktop.saved.stickers = Desktop.saved.stickers.filter(other => other.id !== modelData.id);
    }

    function alignToPixels(value) {
        return Math.round(value * pixelRatio) / pixelRatio;
    }

    x: alignToPixels(Math.max(0, Math.min(centerX, parent.width)) - width / 2)
    y: alignToPixels(Math.max(0, Math.min(centerY, parent.height)) - height / 2)
    width: alignToPixels(aspectRatio >= 1 ? size : size * aspectRatio)
    height: alignToPixels(aspectRatio >= 1 ? size / aspectRatio : size)
    rotation: angle

    Component {
        id: stillImage

        Image {
            asynchronous: true
            mipmap: true
            sourceSize {
                width: 1024
                height: 1024
            }
            source: Desktop.toUrl(sticker.path)
        }
    }

    Component {
        id: animatedImage

        AnimatedImage {
            mipmap: true
            source: Desktop.toUrl(sticker.path)
        }
    }

    Item {
        id: cutout

        anchors {
            fill: parent
            margins: -sticker.outlineMargin
        }
        layer.enabled: true
        visible: false

        Loader {
            id: imageLoader

            anchors {
                fill: parent
                margins: sticker.outlineMargin
            }
            sourceComponent: /\.(gif|webp)$/i.test(sticker.path) ? animatedImage : stillImage
        }
    }

    MultiEffect {
        id: whiteCutout

        anchors.fill: cutout
        source: cutout
        contrast: -1
        brightness: 0.5
        layer.enabled: true
        visible: false
    }

    // Le contour blanc: la même image, en blanc, décalée de 2 px dans chaque direction
    Item {
        anchors.fill: cutout
        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowOpacity: 0.3
            shadowBlur: 0.6
            shadowHorizontalOffset: 2
            shadowVerticalOffset: 4
        }

        Repeater {
            model: [[-2, -2], [0, -2], [2, -2], [-2, 0], [2, 0], [-2, 2], [0, 2], [2, 2]]

            ShaderEffect {
                required property var modelData
                readonly property var source: whiteCutout

                x: modelData[0]
                y: modelData[1]
                width: parent.width
                height: parent.height
            }
        }

        ShaderEffect {
            readonly property var source: cutout

            anchors.fill: parent
        }
    }

    HoverHandler {
        id: hover

        enabled: Desktop.arranging
        margin: 20
        blocking: true
        cursorShape: Qt.OpenHandCursor
    }

    TapHandler {
        enabled: Desktop.arranging
        gesturePolicy: TapHandler.WithinBounds
    }

    DragHandler {
        id: moveDrag

        property point origin

        enabled: sticker.grabbed
        target: null

        onActiveChanged: {
            if (active)
                origin = Qt.point(sticker.centerX, sticker.centerY);
            else
                sticker.save();
        }

        onActiveTranslationChanged: {
            if (!active)
                return;

            sticker.centerX = origin.x + activeTranslation.x;
            sticker.centerY = origin.y + activeTranslation.y;
        }
    }

    Rectangle {
        anchors {
            fill: parent
            margins: -6
        }
        color: "transparent"
        radius: 8
        opacity: Desktop.arranging ? 1 : 0
        visible: opacity > 0
        border {
            width: 1
            color: Qt.alpha("white", 0.7)
        }

        Behavior on opacity {
            NumberAnimation {
                duration: 120
            }
        }

        HandleDot {
            anchors {
                horizontalCenter: parent.right
                verticalCenter: parent.bottom
            }
            icon: Icons.resize

            HoverHandler {
                cursorShape: Qt.SizeFDiagCursor
            }

            TapHandler {
                gesturePolicy: TapHandler.WithinBounds
            }

            DragHandler {
                id: resizeDrag

                property real startSize
                property real startAngle
                property real startDistance
                property real startDirection

                function measure(point) {
                    const center = sticker.mapToItem(null, sticker.width / 2, sticker.height / 2);
                    const dx = point.x - center.x;
                    const dy = point.y - center.y;

                    return {
                        distance: Math.hypot(dx, dy),
                        direction: Math.atan2(dy, dx) * 180 / Math.PI
                    };
                }

                function snapAngle(value) {
                    const turned = (value % 360 + 360) % 360;
                    const straight = Math.round(turned / 45) * 45;

                    return Math.abs(turned - straight) < 4 ? straight % 360 : turned;
                }

                enabled: sticker.grabbed
                target: null

                onActiveChanged: {
                    if (!active) {
                        sticker.save();
                        return;
                    }

                    const start = measure(centroid.scenePressPosition);

                    startSize = sticker.size;
                    startAngle = sticker.angle;
                    startDistance = start.distance;
                    startDirection = start.direction;
                }

                onCentroidChanged: {
                    if (!active || !startDistance)
                        return;

                    const current = measure(centroid.scenePosition);

                    sticker.size = Math.max(48, Math.min(startSize * current.distance / startDistance, 1000));
                    sticker.angle = snapAngle(startAngle + current.direction - startDirection);
                }
            }
        }

        HandleDot {
            anchors {
                horizontalCenter: parent.left
                verticalCenter: parent.top
            }
            icon: Icons.close
            iconRotation: -sticker.angle

            HoverHandler {
                cursorShape: Qt.PointingHandCursor
            }

            TapHandler {
                enabled: sticker.grabbed
                gesturePolicy: TapHandler.WithinBounds
                onTapped: sticker.remove()
            }
        }
    }
}
