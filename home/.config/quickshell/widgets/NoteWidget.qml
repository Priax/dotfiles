import QtQuick
import qs
import qs.components

DesktopWidget {
    id: widget

    widgetName: "note"
    defaultHeight: 220

    HoverHandler {
        onHoveredChanged: Desktop.typing = hovered || editor.activeFocus
    }

    Connections {
        target: Desktop.saved

        function onNoteChanged() {
            if (editor.text !== Desktop.saved.note && !editor.activeFocus)
                editor.text = Desktop.saved.note;
        }
    }

    Timer {
        id: saveDelay

        interval: 800
        onTriggered: Desktop.saved.note = editor.text
    }

    Flickable {
        id: page

        function keepCursorVisible() {
            const cursor = editor.cursorRectangle;
            const lowest = cursor.y;
            const highest = cursor.y + cursor.height - height;

            contentY = Math.max(0, Math.min(contentY, lowest), highest);
        }

        anchors {
            fill: parent
            margins: 16
        }
        contentHeight: editor.height
        interactive: contentHeight > height
        clip: true

        TextEdit {
            id: editor

            width: page.width
            height: Math.max(page.height, implicitHeight)
            wrapMode: TextEdit.Wrap
            textFormat: TextEdit.PlainText
            selectByMouse: true
            color: Theme.text
            font {
                family: Theme.fontFamily
                pixelSize: 14
            }

            Component.onCompleted: text = Desktop.saved.note
            onTextChanged: {
                if (activeFocus)
                    saveDelay.restart();
            }
            onActiveFocusChanged: Desktop.typing = activeFocus
            onCursorRectangleChanged: page.keepCursorVisible()
            Keys.onEscapePressed: Desktop.typing = false

            TapHandler {
                onTapped: widget.parent.textFieldClicked()
            }

            Label {
                visible: !editor.text && !editor.preeditText
                text: "Champ de texte"
                color: Theme.muted
            }
        }
    }
}
