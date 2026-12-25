import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs
import qs.components

PanelWindow {
    id: panel

    readonly property var keyNames: ({
            Return: "Entrée",
            Escape: "Échap",
            Space: "Espace",
            Print: "Impr écran",
            equal: "=",
            parenright: ")",
            left: "←",
            right: "→",
            up: "↑",
            down: "↓",
            "mouse:272": "clic gauche",
            "mouse:273": "clic droit",
            mouse_up: "molette",
            mouse_down: "molette"
        })
    readonly property var modifiers: [
        { bit: 64, name: "Super" },
        { bit: 4, name: "Ctrl" },
        { bit: 8, name: "Alt" },
        { bit: 1, name: "Maj" }
    ]
    property var groups: []

    function close() {
        Desktop.shortcutsOpen = false;
    }

    function keyName(bind) {
        if (!bind.key || bind.key.startsWith("code:")) {
            const code = bind.keycode || Number(bind.key.slice(5));
            return String((code - 9) % 10);
        }

        return keyNames[bind.key] ?? (bind.key.length === 1 ? bind.key.toUpperCase() : bind.key);
    }

    function modifierNames(bind) {
        return modifiers.filter(modifier => bind.modmask & modifier.bit).map(modifier => modifier.name);
    }

    function mergeBinds(binds) {
        const rows = new Map();

        for (const bind of binds.filter(b => b.description)) {
            const held = modifierNames(bind);
            const id = held.join("+") + bind.description;
            const key = keyName(bind);

            if (!rows.has(id))
                rows.set(id, { held, keys: [], description: bind.description });

            const row = rows.get(id);

            if (!row.keys.includes(key))
                row.keys.push(key);
        }

        return [...rows.values()];
    }

    function groupRows(rows) {
        const groups = [];

        for (const row of rows) {
            const [name, ...rest] = row.description.split(": ");
            const keys = row.keys.length > 4 ? `${row.keys[0]}…${row.keys[row.keys.length - 1]}` : row.keys.join(" ");
            const line = { keys: [...row.held, keys], text: rest.join(": ") };

            const group = groups.find(g => g.name === name);

            if (group)
                group.rows.push(line);
            else
                groups.push({ name, rows: [line] });
        }

        return groups;
    }

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    exclusionMode: ExclusionMode.Ignore
    color: Theme.scrim

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "shortcuts"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    Process {
        running: true
        command: ["hyprctl", "binds", "-j"]
        stdout: StdioCollector {
            onStreamFinished: panel.groups = panel.groupRows(panel.mergeBinds(JSON.parse(text)))
        }
    }

    MouseArea {
        anchors.fill: parent
        focus: true
        onClicked: panel.close()
        Keys.onEscapePressed: panel.close()
    }

    Flow {
        anchors.centerIn: parent
        width: Math.min(parent.width - 80, 1400)
        height: Math.min(parent.height - 80, 860)
        flow: Flow.TopToBottom
        spacing: 16

        Repeater {
            model: panel.groups

            Rectangle {
                id: card

                required property var modelData

                width: (parent.width - 32) / 3
                height: content.implicitHeight + 32
                radius: 24
                color: Theme.panel

                ColumnLayout {
                    id: content

                    anchors {
                        left: parent.left
                        right: parent.right
                        top: parent.top
                        margins: 16
                    }
                    spacing: 6

                    Label {
                        text: card.modelData.name
                        color: Theme.accent
                        font {
                            pixelSize: 17
                            bold: true
                        }
                    }

                    Repeater {
                        model: card.modelData.rows

                        RowLayout {
                            id: row

                            required property var modelData

                            spacing: 4

                            Label {
                                Layout.fillWidth: true
                                text: row.modelData.text
                                wrapMode: Text.Wrap
                                font.pixelSize: 13
                            }

                            Repeater {
                                model: row.modelData.keys

                                Rectangle {
                                    id: key

                                    required property string modelData

                                    implicitWidth: keyLabel.implicitWidth + 14
                                    implicitHeight: 24
                                    radius: 7
                                    color: Theme.raised

                                    Label {
                                        id: keyLabel

                                        anchors.centerIn: parent
                                        text: key.modelData
                                        color: Theme.accent
                                        font {
                                            pixelSize: 12
                                            bold: true
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
