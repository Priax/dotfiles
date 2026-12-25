import QtQuick
import QtQuick.Layouts
import qs

ColumnLayout {
    id: picker

    property date initialDay
    readonly property int firstYear: 1900
    readonly property int year: firstYear + years.currentIndex
    readonly property int daysInMonth: new Date(year, months.currentIndex + 1, 0).getDate()

    signal picked(day: date)
    signal todayRequested
    signal cancelled

    spacing: 10

    Component.onCompleted: {
        years.show(initialDay.getFullYear() - firstYear);
        months.show(initialDay.getMonth());
        days.show(initialDay.getDate() - 1);
    }

    component DateColumn: Item {
        id: column

        property int count
        property int limit: count
        property int wantedIndex: 0
        property var labelOf: index => index + 1
        readonly property alias currentIndex: list.currentIndex

        function select(index) {
            wantedIndex = Math.max(0, Math.min(index, limit - 1));
            list.currentIndex = wantedIndex;
        }

        function show(index) {
            select(index);
            list.positionViewAtIndex(index, ListView.Center);
        }

        Layout.fillWidth: true
        Layout.fillHeight: true
        onLimitChanged: list.currentIndex = Math.min(wantedIndex, limit - 1)

        ListView {
            id: list

            readonly property real rowHeight: height / 5

            anchors.fill: parent
            clip: true
            model: column.count
            snapMode: ListView.SnapToItem
            highlightRangeMode: ListView.StrictlyEnforceRange
            highlightMoveDuration: 120
            preferredHighlightBegin: rowHeight * 2
            preferredHighlightEnd: rowHeight * 3
            onMovementEnded: column.select(currentIndex)

            delegate: Label {
                id: choice

                required property int index

                width: list.width
                height: list.rowHeight
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                visible: index < column.limit
                text: column.labelOf(index)
                color: ListView.isCurrentItem ? Theme.accent : Theme.text
                opacity: ListView.isCurrentItem ? 1 : 0.5
                font.bold: ListView.isCurrentItem

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: column.select(choice.index)
                }
            }
        }

        MouseArea {
            property int turned: 0

            anchors.fill: parent
            acceptedButtons: Qt.NoButton

            onWheel: e => {
                turned += e.angleDelta.y;
                const steps = Math.trunc(turned / 120);

                turned -= steps * 120;
                column.select(column.currentIndex - steps);
            }
        }
    }

    RowLayout {
        PillButton {
            label: Icons.back
            onClicked: picker.cancelled()
        }

        Label {
            Layout.fillWidth: true
            text: "Choisir une date"
            elide: Text.ElideRight
            color: Theme.accent
            font {
                pixelSize: 16
                bold: true
            }
        }
    }

    Item {
        Layout.fillWidth: true
        Layout.fillHeight: true

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            height: parent.height / 5
            radius: height / 2
            color: Theme.raised
        }

        RowLayout {
            anchors.fill: parent
            spacing: 0

            DateColumn {
                id: days

                Layout.preferredWidth: 2
                count: 31
                limit: picker.daysInMonth
            }

            DateColumn {
                id: months

                Layout.preferredWidth: 4
                count: 12
                labelOf: index => Qt.locale().standaloneMonthName(index)
            }

            DateColumn {
                id: years

                Layout.preferredWidth: 3
                count: 201
                labelOf: index => picker.firstYear + index
            }
        }
    }

    RowLayout {
        PillButton {
            label: "Aujourd'hui"
            fontSize: 14
            onClicked: picker.todayRequested()
        }

        Item {
            Layout.fillWidth: true
        }

        PillButton {
            label: "Afficher"
            fontSize: 14
            filled: true
            onClicked: picker.picked(new Date(picker.year, months.currentIndex, days.currentIndex + 1))
        }
    }
}
