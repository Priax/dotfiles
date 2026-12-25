import QtQuick
import QtQuick.Layouts
import Quickshell
import qs
import qs.components

DesktopWidget {
    id: widget

    property int monthOffset: 0
    readonly property date month: new Date(clock.date.getFullYear(), clock.date.getMonth() + monthOffset, 1)
    readonly property int daysBeforeMonth: (month.getDay() + 6) % 7

    widgetName: "calendar"
    defaultHeight: content.implicitHeight + 32
    minimumWidth: 260
    minimumHeight: 240

    SystemClock {
        id: clock

        precision: SystemClock.Hours
    }

    ColumnLayout {
        id: content

        anchors {
            fill: parent
            margins: 16
        }
        spacing: 8

        RowLayout {
            Label {
                Layout.fillWidth: true
                text: widget.month.toLocaleDateString(Qt.locale(), "MMMM yyyy")
                color: Theme.accent
                font {
                    pixelSize: 16
                    bold: true
                }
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

                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.preferredWidth: 1
                    implicitHeight: 30

                    Rectangle {
                        anchors.centerIn: parent
                        visible: cell.isToday
                        width: Math.min(parent.width, parent.height)
                        height: width
                        radius: width / 2
                        color: Theme.accent
                    }

                    Label {
                        anchors.centerIn: parent
                        text: cell.day.getDate()
                        opacity: cell.isInMonth ? 1 : 0.35
                        color: cell.isToday ? Theme.accentText : Theme.text
                        font.pixelSize: Math.round(Math.min(cell.width * 0.34, cell.height * 0.43))
                    }
                }
            }
        }
    }
}
