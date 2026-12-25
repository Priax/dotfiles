import QtQuick
import QtQuick.Layouts
import Quickshell
import qs
import qs.components
import "recurrence.mjs" as Recurrence

DesktopWidget {
    id: widget

    property int monthOffset: 0
    property var openedDay: null
    property bool choosingDate: false
    readonly property bool dayVisible: openedDay !== null && !choosingDate
    property string chosenRepeat: "once"
    readonly property var events: Desktop.saved.events
    readonly property date month: new Date(clock.date.getFullYear(), clock.date.getMonth() + monthOffset, 1)
    readonly property int daysBeforeMonth: (month.getDay() + 6) % 7
    readonly property var repeatLabels: ({ week: "Chaque semaine", month: "Chaque mois", year: "Chaque année" })

    function openDay(day) {
        openedDay = day;
        Desktop.typing = true;
    }

    function closeDay() {
        openedDay = null;
        chosenRepeat = "once";
        newEvent.text = "";
        Desktop.typing = false;
    }

    function showDay(day) {
        const today = clock.date;

        monthOffset = (day.getFullYear() - today.getFullYear()) * 12 + day.getMonth() - today.getMonth();
        choosingDate = false;
        openDay(day);
    }

    function showToday() {
        const today = clock.date;

        if (openedDay)
            return showDay(new Date(today.getFullYear(), today.getMonth(), today.getDate()));

        monthOffset = 0;
        choosingDate = false;
    }

    function closePicker() {
        choosingDate = false;
        Desktop.typing = dayVisible;
    }

    function titleOf(day) {
        const isThisYear = day.getFullYear() === clock.date.getFullYear();

        return day.toLocaleDateString(Qt.locale(), isThisYear ? "dddd d MMMM" : "ddd d MMM yyyy");
    }

    function addEvent(text) {
        if (!text)
            return;

        const day = Qt.formatDate(openedDay, "yyyy-MM-dd");

        Desktop.saved.events = [...events,
            { day, text, repeat: chosenRepeat }
        ];
        chosenRepeat = "once";
    }

    function removeEvent(index) {
        Desktop.saved.events = events.filter((event, i) => i !== index);
    }

    widgetName: "calendar"
    defaultHeight: monthView.implicitHeight + 32
    minimumWidth: 260
    minimumHeight: 240

    component DateTitle: Label {
        id: title

        Layout.fillWidth: true
        elide: Text.ElideRight
        color: Theme.accent
        font {
            pixelSize: 16
            bold: true
        }

        Rectangle {
            anchors.centerIn: titleMouse
            z: -1
            visible: titleMouse.containsMouse
            width: titleMouse.width + 16
            height: 30
            radius: height / 2
            color: Theme.raised
        }

        MouseArea {
            id: titleMouse

            width: title.contentWidth
            height: parent.height
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: widget.choosingDate = true
        }
    }

    SystemClock {
        id: clock

        precision: SystemClock.Hours
    }

    HoverHandler {
        enabled: widget.dayVisible
        onHoveredChanged: {
            if (enabled)
                Desktop.typing = hovered || newEvent.input.activeFocus;
        }
    }

    ColumnLayout {
        id: monthView

        anchors {
            fill: parent
            margins: 16
        }
        visible: widget.openedDay === null && !widget.choosingDate
        spacing: 8

        RowLayout {
            DateTitle {
                text: widget.month.toLocaleDateString(Qt.locale(), "MMMM yyyy")
            }

            PillButton {
                label: Icons.previous
                onClicked: widget.monthOffset--
            }

            PillButton {
                label: Icons.next
                onClicked: widget.monthOffset++
            }
        }

        GridLayout {
            columns: 7
            rowSpacing: 2
            columnSpacing: 0

            Repeater {
                model: ["L", "M", "M", "J", "V", "S", "D"]

                Label {
                    required property string modelData

                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    horizontalAlignment: Text.AlignHCenter
                    text: modelData
                    color: Theme.muted
                    font.pixelSize: 12
                }
            }

            Repeater {
                model: 42

                Item {
                    id: cell

                    required property int index
                    readonly property int dayOfMonth: index + 1 - widget.daysBeforeMonth
                    readonly property date day: new Date(widget.month.getFullYear(), widget.month.getMonth(), dayOfMonth)
                    readonly property bool isToday: day.toDateString() === clock.date.toDateString()
                    readonly property bool isInMonth: day.getMonth() === widget.month.getMonth()
                    readonly property bool hasEvents: widget.events.some(event => Recurrence.occursOn(event, day))

                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.preferredWidth: 1
                    implicitHeight: 30

                    Rectangle {
                        anchors.centerIn: parent
                        visible: cell.isToday || mouse.containsMouse
                        width: Math.min(parent.width, parent.height)
                        height: width
                        radius: width / 2
                        color: cell.isToday ? Theme.accent : Theme.raised
                    }

                    Label {
                        anchors.centerIn: parent
                        text: cell.day.getDate()
                        opacity: cell.isInMonth ? 1 : 0.35
                        color: cell.isToday ? Theme.accentText : Theme.text
                        font.pixelSize: Math.round(Math.min(cell.width * 0.34, cell.height * 0.43))
                    }

                    Rectangle {
                        anchors {
                            horizontalCenter: parent.horizontalCenter
                            verticalCenter: parent.verticalCenter
                            verticalCenterOffset: Math.min(cell.width, cell.height) * 0.36
                        }
                        visible: cell.hasEvents
                        width: Math.max(5, Math.round(Math.min(cell.width, cell.height) * 0.16))
                        height: width
                        radius: width / 2
                        opacity: cell.isInMonth ? 1 : 0.35
                        color: cell.isToday ? Theme.accentText : Theme.accent
                    }

                    MouseArea {
                        id: mouse

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: widget.openDay(cell.day)
                    }
                }
            }
        }
    }

    ColumnLayout {
        anchors {
            fill: parent
            margins: 16
        }
        visible: widget.dayVisible
        spacing: 10

        RowLayout {
            PillButton {
                label: Icons.back
                onClicked: widget.closeDay()
            }

            DateTitle {
                text: widget.openedDay ? widget.titleOf(widget.openedDay) : ""
            }
        }

        ListView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            interactive: contentHeight > height
            clip: true
            spacing: 4
            model: {
                if (!widget.openedDay)
                    return [];

                const numbered = widget.events.map((event, index) => ({ event, index }));
                return numbered.filter(entry => Recurrence.occursOn(entry.event, widget.openedDay));
            }

            delegate: RowLayout {
                id: row

                required property var modelData

                width: ListView.view.width
                spacing: 4

                ColumnLayout {
                    spacing: 0

                    Label {
                        Layout.fillWidth: true
                        text: row.modelData.event.text
                        wrapMode: Text.Wrap
                    }

                    Label {
                        text: widget.repeatLabels[row.modelData.event.repeat] ?? ""
                        visible: text !== ""
                        color: Theme.muted
                        font.pixelSize: 12
                    }
                }

                PillButton {
                    Layout.alignment: Qt.AlignTop
                    label: Icons.close
                    onClicked: widget.removeEvent(row.modelData.index)
                }
            }

            Label {
                anchors.centerIn: parent
                visible: parent.count === 0
                text: "Aucun évènement"
                color: Theme.muted
            }
        }

        RowLayout {
            visible: newEvent.text !== ""
            spacing: 4

            Repeater {
                model: [
                    { name: "once", label: "Une fois" },
                    { name: "week", label: "Semaine" },
                    { name: "month", label: "Mois" },
                    { name: "year", label: "Année" }
                ]

                PillButton {
                    required property var modelData

                    Layout.fillWidth: true
                    implicitHeight: 28
                    label: modelData.label
                    fontSize: 12
                    filled: widget.chosenRepeat === modelData.name
                    onClicked: widget.chosenRepeat = modelData.name
                }
            }
        }

        InputField {
            id: newEvent

            Layout.fillWidth: true
            placeholder: "Ajouter un évènement"

            onAccepted: {
                widget.addEvent(text.trim());
                text = "";
            }
            onEscaped: widget.closeDay()
            onTapped: widget.parent.textFieldClicked()
            input.onActiveFocusChanged: Desktop.typing = input.activeFocus
        }
    }

    Loader {
        anchors {
            fill: parent
            margins: 16
        }
        active: widget.choosingDate

        sourceComponent: DatePicker {
            initialDay: widget.openedDay ?? (widget.monthOffset === 0 ? clock.date : widget.month)
            onPicked: day => widget.showDay(day)
            onTodayRequested: widget.showToday()
            onCancelled: widget.closePicker()
        }
    }
}
