import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs
import qs.components

ColumnLayout {
    id: history

    property var notifications: []
    property bool expanded: false

    function toPlainText(markup) {
        const characters = {
            "&lt;": "<",
            "&gt;": ">",
            "&quot;": "\"",
            "&#39;": "'",
            "&apos;": "'",
            "&amp;": "&"
        };
        const text = (markup ?? "").replace(/<[^>]*>/g, "");

        return text.replace(/&(lt|gt|quot|#39|apos|amp);/g, entity => characters[entity]).trim();
    }

    function read(output) {
        const [shown, past, ...timeLines] = output.split("\n");
        const times = new Map(timeLines.map(line => line.split(" ")));
        const all = [...JSON.parse(shown || "[]"), ...JSON.parse(past || "[]")];

        notifications = all.sort((a, b) => b.id - a.id).map(notification => toCard(notification, times));
    }

    function toCard(notification, times) {
        return {
            application: notification.app_name ?? "",
            title: toPlainText(notification.summary),
            body: toPlainText(notification.body),
            time: times.get(String(notification.id)) ?? ""
        };
    }

    function clear() {
        Quickshell.execDetached(["sh", "-c", `
            modes=$(makoctl mode)
            pkill mako
            sleep 0.3
            mako &
            sleep 0.5
            makoctl mode -s $modes
        `]);
        notifications = [];
    }

    spacing: 12

    Process {
        running: true
        command: ["sh", "-c", `
            for list in list history; do
                makoctl $list -j | tr -d '\\n'
                echo
            done
            cat "$XDG_RUNTIME_DIR/notification-times"
        `]
        stdout: StdioCollector {
            onStreamFinished: history.read(text)
        }
    }

    RowLayout {
        Label {
            Layout.fillWidth: true
            text: "Notifications"
            color: Theme.accent
            font {
                pixelSize: 18
                bold: true
            }
        }

        PillButton {
            label: history.expanded ? Icons.collapse : Icons.expand
            onClicked: history.expanded = !history.expanded
        }

        PillButton {
            label: "Tout effacer"
            enabled: history.notifications.length > 0
            onClicked: history.clear()
        }
    }

    ListView {
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        spacing: 8
        model: history.notifications

        Label {
            anchors.centerIn: parent
            visible: history.notifications.length === 0
            text: "Rien pour l'instant"
            color: Theme.muted
            font.pixelSize: 15
        }

        delegate: Rectangle {
            id: card

            required property var modelData

            function copy() {
                const text = [modelData.title, modelData.body].filter(part => part).join("\n");

                Quickshell.execDetached(["wl-copy", "--", text]);
                copied.restart();
            }

            width: ListView.view.width
            height: content.implicitHeight + 24
            radius: 16
            color: Theme.raised
            border {
                width: mouse.containsMouse ? 2 : 0
                color: Theme.accent
            }

            Timer {
                id: copied

                interval: 1500
            }

            MouseArea {
                id: mouse

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: card.copy()
            }

            ColumnLayout {
                id: content

                anchors {
                    left: parent.left
                    right: parent.right
                    verticalCenter: parent.verticalCenter
                    margins: 14
                }
                spacing: 4

                RowLayout {
                    Label {
                        Layout.fillWidth: true
                        text: card.modelData.application
                        elide: Text.ElideRight
                        color: Theme.muted
                        font.pixelSize: 12
                    }

                    Label {
                        text: copied.running ? "Copié" : card.modelData.time
                        color: copied.running ? Theme.accent : Theme.muted
                        font.pixelSize: 12
                    }
                }

                Label {
                    Layout.fillWidth: true
                    text: card.modelData.title
                    wrapMode: Text.Wrap
                    font {
                        pixelSize: 15
                        bold: true
                    }
                }

                Label {
                    Layout.fillWidth: true
                    visible: text !== ""
                    text: card.modelData.body
                    wrapMode: Text.Wrap
                    maximumLineCount: history.expanded ? 1000 : 6
                    elide: Text.ElideRight
                }
            }
        }
    }
}
