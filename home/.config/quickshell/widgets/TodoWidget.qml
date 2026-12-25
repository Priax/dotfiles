import QtQuick
import QtQuick.Layouts
import qs
import qs.components

DesktopWidget {
    id: widget

    readonly property var tasks: Desktop.saved.tasks

    function addTask(text) {
        if (text)
            Desktop.saved.tasks = [...tasks,
                { text, done: false }
            ];
    }

    function toggleTask(index) {
        Desktop.saved.tasks = tasks.map((task, i) => i === index ? {
                text: task.text,
                done: !task.done
            } : task);
    }

    function removeTask(index) {
        Desktop.saved.tasks = tasks.filter((task, i) => i !== index);
    }

    widgetName: "todo"
    defaultHeight: content.implicitHeight + 32
    minimumWidth: 220
    minimumHeight: 160

    HoverHandler {
        onHoveredChanged: Desktop.typing = hovered || newTask.input.activeFocus
    }

    ColumnLayout {
        id: content

        anchors {
            fill: parent
            margins: 16
        }
        spacing: 10

        Label {
            text: "À faire"
            color: Theme.accent
            font {
                pixelSize: 18
                bold: true
            }
        }

        ListView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredHeight: Math.min(contentHeight, 320)
            interactive: contentHeight > height
            clip: true
            spacing: 4
            model: widget.tasks

            delegate: RowLayout {
                id: row

                required property var modelData
                required property int index

                width: ListView.view.width
                spacing: 4

                PillButton {
                    Layout.alignment: Qt.AlignTop
                    label: row.modelData.done ? Icons.checked : Icons.unchecked
                    onClicked: widget.toggleTask(row.index)
                }

                Label {
                    Layout.fillWidth: true
                    text: row.modelData.text
                    wrapMode: Text.Wrap
                    color: row.modelData.done ? Theme.muted : Theme.text
                    font.strikeout: row.modelData.done
                }

                PillButton {
                    Layout.alignment: Qt.AlignTop
                    label: Icons.close
                    onClicked: widget.removeTask(row.index)
                }
            }
        }

        InputField {
            id: newTask

            Layout.fillWidth: true
            placeholder: "Ajouter une tâche"

            onAccepted: {
                widget.addTask(text.trim());
                text = "";
            }
            onEscaped: Desktop.typing = false
            onTapped: widget.parent.textFieldClicked()
            input.onActiveFocusChanged: Desktop.typing = input.activeFocus
        }
    }
}
