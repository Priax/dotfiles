import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs
import qs.components
import qs.services

PanelWindow {
    id: panel

    function close() {
        Desktop.appearanceOpen = false;
    }

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "appearance"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    WallhavenClient {
        id: wallhavenClient
    }

    MouseArea {
        anchors.fill: parent
        onClicked: panel.close()
    }

    Rectangle {
        anchors {
            left: parent.left
            right: parent.right
            bottom: parent.bottom
            margins: 10
        }
        height: 400
        radius: 24
        color: Theme.panel

        Keys.onEscapePressed: panel.close()

        MouseArea {
            anchors.fill: parent
        }

        ColumnLayout {
            anchors {
                fill: parent
                margins: 16
            }
            spacing: 12

            RowLayout {
                Repeater {
                    model: [
                        { name: "wallpapers", label: Icons.wallpapers + "  Mes fonds" },
                        { name: "online", label: Icons.online + "  En ligne" },
                        { name: "stickers", label: Icons.stickers + "  Autocollants" },
                        { name: "widgets", label: Icons.widgets + "  Widgets" }
                    ]

                    PillButton {
                        required property var modelData

                        label: modelData.label
                        filled: Desktop.appearanceTab === modelData.name
                        onClicked: Desktop.appearanceTab = modelData.name
                    }
                }

                Item {
                    Layout.fillWidth: true
                }

                Loader {
                    sourceComponent: tab.item?.toolbar ?? null
                }

                Item {
                    implicitWidth: 24
                }

                PillButton {
                    label: Icons.close
                    onClicked: panel.close()
                }
            }

            Loader {
                id: tab

                Layout.fillWidth: true
                Layout.fillHeight: true
                focus: true
                sourceComponent: {
                    switch (Desktop.appearanceTab) {
                    case "online":
                        return onlineTab;
                    case "stickers":
                        return stickersTab;
                    case "widgets":
                        return widgetsTab;
                    default:
                        return wallpapersTab;
                    }
                }
            }
        }
    }

    Component {
        id: wallpapersTab

        WallpapersTab {}
    }

    Component {
        id: onlineTab

        OnlineTab {
            client: wallhavenClient
        }
    }

    Component {
        id: stickersTab

        StickersTab {}
    }

    Component {
        id: widgetsTab

        WidgetsTab {}
    }
}
