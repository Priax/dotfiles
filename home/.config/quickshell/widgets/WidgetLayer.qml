import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs

PanelWindow {
    id: layer

    property bool acceptsKeyboard: false
    property bool demandsKeyboard: false

    screen: Quickshell.screens.find(s => s.name.startsWith("eDP")) ?? Quickshell.screens[0] ?? null
    visible: Desktop.saved.widgetsVisible
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"

    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "widgets"
    WlrLayershell.keyboardFocus: {
        if (!acceptsKeyboard)
            return WlrKeyboardFocus.None;
        return demandsKeyboard ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.OnDemand;
    }

    onAcceptsKeyboardChanged: demandsKeyboard = false

    Binding {
        target: layer
        property: "acceptsKeyboard"
        value: Desktop.typing
        when: !grid.held
        restoreMode: Binding.RestoreNone
    }

    Connections {
        target: Hyprland

        function onRawEvent(event) {
            if (event.name === "openwindow")
                Desktop.typing = false;
        }
    }

    MouseArea {
        id: background

        property point pressPoint

        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton

        onPressed: e => pressPoint = Qt.point(e.x, e.y)
        onClicked: e => {
            Desktop.typing = false;
            Desktop.arranging = false;

            if (e.button === Qt.RightButton)
                Desktop.openAppearance("wallpapers");
        }

        Rectangle {
            visible: background.pressedButtons & Qt.LeftButton
            x: Math.min(background.pressPoint.x, background.mouseX)
            y: Math.min(background.pressPoint.y, background.mouseY)
            width: Math.abs(background.mouseX - background.pressPoint.x)
            height: Math.abs(background.mouseY - background.pressPoint.y)
            radius: 4
            color: Qt.alpha(Theme.accent, 0.25)
            border {
                width: 1
                color: Theme.accent
            }
        }
    }

    DropArea {
        anchors.fill: parent
        keys: ["text/uri-list"]

        onDropped: e => {
            const images = e.urls.filter(url => /^file:.*\.(png|webp|gif|svg|jpe?g)$/i.test(url.toString()));

            if (images.length > 0)
                Desktop.importStickers(images.map(Desktop.toPath), e.x, e.y);
        }

        Rectangle {
            anchors {
                fill: parent
                margins: 10
            }
            visible: parent.containsDrag
            radius: 24
            color: Qt.alpha(Theme.accent, 0.15)
            border {
                width: 2
                color: Theme.accent
            }
        }
    }

    WidgetGrid {
        id: grid

        anchors.fill: parent

        onTextFieldClicked: {
            if (layer.acceptsKeyboard && !Window.active)
                layer.demandsKeyboard = true;
        }

        Window.onActiveChanged: {
            if (Window.active)
                layer.demandsKeyboard = false;
        }

        ClockWidget {
            startX: 40
            startY: 40
        }

        TodoWidget {
            startX: 40
            startY: 220
        }

        MusicWidget {
            startX: parent.width - width - 40
            startY: parent.height - height - 40
        }

        CalendarWidget {
            startX: parent.width - width - 40
            startY: 40
        }

        NoteWidget {
            startX: 380
            startY: 40
        }

        SystemWidget {
            startX: 40
            startY: parent.height - height - 40
        }
    }

    Item {
        anchors.fill: parent

        Repeater {
            model: ScriptModel {
                objectProp: "id"
                values: Desktop.saved.stickers
            }

            Sticker {}
        }
    }
}
