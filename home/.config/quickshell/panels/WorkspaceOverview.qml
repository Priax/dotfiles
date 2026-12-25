import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs
import qs.components

PanelWindow {
    id: overview

    readonly property int gap: 16
    readonly property int workspaceCount: Math.max(5, ...Hyprland.workspaces.values.map(w => w.id))
    readonly property int columns: workspaceCount > 6 ? 4 : 3
    readonly property real cardWidth: Math.floor((width * 0.92 - gap * (columns - 1)) / columns)
    readonly property real cardHeight: Math.floor(cardWidth * height / width)
    readonly property var monitor: Hyprland.monitorFor(screen)

    property int selected: Hyprland.focusedWorkspace?.id ?? 1

    function close() {
        Desktop.overviewOpen = false;
    }

    function goTo(workspace) {
        close();
        Hyprland.dispatch(`hl.dsp.focus({ workspace = ${workspace} })`);
    }

    function select(workspace) {
        selected = Math.max(1, Math.min(workspace, workspaceCount));
    }

    function cardX(workspace) {
        return (workspace - 1) % columns * (cardWidth + gap);
    }

    function cardY(workspace) {
        return Math.floor((workspace - 1) / columns) * (cardHeight + gap);
    }

    function workspaceAt(x, y) {
        const column = Math.floor(x / (cardWidth + gap));
        const row = Math.floor(y / (cardHeight + gap));
        const workspace = row * columns + column + 1;
        const inside = x >= 0 && y >= 0 && column < columns && workspace <= workspaceCount;

        return inside ? workspace : 0;
    }

    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    exclusionMode: ExclusionMode.Ignore
    color: Theme.scrim

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "overview"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    Component.onCompleted: Hyprland.refreshToplevels()

    Connections {
        target: Hyprland

        function onRawEvent(event) {
            if (["openwindow", "closewindow", "movewindowv2", "changefloatingmode"].includes(event.name))
                Hyprland.refreshToplevels();
        }
    }

    MouseArea {
        anchors.fill: parent
        onClicked: overview.close()
    }

    Item {
        anchors.centerIn: parent
        width: overview.columns * (overview.cardWidth + overview.gap) - overview.gap
        height: Math.ceil(overview.workspaceCount / overview.columns) * (overview.cardHeight + overview.gap) - overview.gap
        focus: true

        Keys.onEscapePressed: overview.close()
        Keys.onReturnPressed: overview.goTo(overview.selected)
        Keys.onLeftPressed: overview.select(overview.selected - 1)
        Keys.onRightPressed: overview.select(overview.selected + 1)
        Keys.onUpPressed: overview.select(overview.selected - overview.columns)
        Keys.onDownPressed: overview.select(overview.selected + overview.columns)

        Repeater {
            model: overview.workspaceCount

            Rectangle {
                id: card

                required property int index
                readonly property int workspace: index + 1

                x: overview.cardX(workspace)
                y: overview.cardY(workspace)
                width: overview.cardWidth
                height: overview.cardHeight
                color: Theme.raised

                Image {
                    anchors.fill: parent
                    asynchronous: true
                    sourceSize.width: overview.cardWidth
                    fillMode: Image.PreserveAspectCrop
                    source: Desktop.toUrl(Desktop.wallpaperImage)
                }

                Label {
                    anchors.centerIn: parent
                    text: card.workspace
                    color: "white"
                    style: Text.Outline
                    styleColor: "#80000000"
                    font {
                        pixelSize: 40
                        bold: true
                    }
                }

                Rectangle {
                    anchors {
                        fill: parent
                        margins: -4
                    }
                    color: "transparent"
                    radius: 8
                    border {
                        width: overview.selected === card.workspace ? 4 : 0
                        color: Theme.accent
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    onClicked: overview.goTo(card.workspace)
                }
            }
        }

        Repeater {
            model: ScriptModel {
                values: Hyprland.toplevels.values.filter(w => w.workspace?.id > 0 && w.lastIpcObject?.size)
            }

            Item {
                id: preview

                required property var modelData
                readonly property var details: modelData.lastIpcObject
                readonly property var monitor: modelData.workspace?.monitor ?? overview.monitor
                readonly property int workspace: modelData.workspace?.id ?? 1
                readonly property string address: `address:0x${modelData.address}`
                readonly property real scaleDown: overview.cardWidth / (monitor.width / monitor.scale)
                readonly property real restingX: overview.cardX(workspace) + (details.at[0] - monitor.x) * scaleDown
                readonly property real restingY: overview.cardY(workspace) + (details.at[1] - monitor.y) * scaleDown

                function dropOn(target) {
                    if (target > 0 && target !== workspace) {
                        const move = `workspace = ${target}, follow = false, window = "${address}"`;
                        Hyprland.dispatch(`hl.dsp.window.move({ ${move} })`);
                    }

                    x = Qt.binding(() => restingX);
                    y = Qt.binding(() => restingY);
                }

                x: restingX
                y: restingY
                z: mouse.drag.active ? 2 : details.floating ? 1 : 0
                width: details.size[0] * scaleDown
                height: details.size[1] * scaleDown

                ScreencopyView {
                    anchors.fill: parent
                    captureSource: preview.modelData.wayland
                    live: true
                }

                Rectangle {
                    anchors.fill: parent
                    color: "transparent"
                    radius: 4
                    border {
                        width: mouse.containsMouse ? 3 : 1
                        color: mouse.containsMouse ? Theme.accent : Theme.muted
                    }
                }

                MouseArea {
                    id: mouse

                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                    cursorShape: Qt.PointingHandCursor
                    drag.target: preview

                    onClicked: e => {
                        if (e.button === Qt.MiddleButton) {
                            Hyprland.dispatch(`hl.dsp.window.close({ window = "${preview.address}" })`);
                            return;
                        }

                        overview.close();
                        Hyprland.dispatch(`hl.dsp.focus({ window = "${preview.address}" })`);
                    }

                    drag.onActiveChanged: {
                        if (drag.active)
                            return;

                        const centerX = preview.x + preview.width / 2;
                        const centerY = preview.y + preview.height / 2;

                        preview.dropOn(overview.workspaceAt(centerX, centerY));
                    }
                }
            }
        }
    }
}
