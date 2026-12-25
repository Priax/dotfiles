import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import qs
import qs.components

DesktopWidget {
    id: widget

    property real processorLoad: 0
    property real memoryLoad: 0
    property real previousTotal: 0
    property real previousIdle: 0

    function measureProcessor() {
        statFile.reload();

        const times = statFile.text().split("\n")[0].trim().split(/\s+/).slice(1, 9).map(Number);
        const total = times.reduce((sum, time) => sum + time, 0);
        const idle = times[3] + times[4];

        if (total > previousTotal)
            processorLoad = 1 - (idle - previousIdle) / (total - previousTotal);

        previousTotal = total;
        previousIdle = idle;
    }

    function measureMemory() {
        memoryFile.reload();

        const read = name => Number(memoryFile.text().match(new RegExp(name + ":\\s+(\\d+)"))?.[1] ?? 1);

        memoryLoad = 1 - read("MemAvailable") / read("MemTotal");
    }

    widgetName: "system"
    defaultHeight: content.implicitHeight + 32
    minimumWidth: 200
    minimumHeight: defaultHeight

    component LoadRow: ColumnLayout {
        id: row

        property string title
        property real load

        spacing: 6

        RowLayout {
            Label {
                Layout.fillWidth: true
                text: row.title
                color: Theme.accent
                font.bold: true
            }

            Label {
                text: Math.round(row.load * 100) + "%"
                color: Theme.muted
                font.pixelSize: 13
            }
        }

        LevelBar {
            Layout.fillWidth: true
            value: row.load
        }
    }

    FileView {
        id: statFile

        path: "/proc/stat"
        blockLoading: true
    }

    FileView {
        id: memoryFile

        path: "/proc/meminfo"
        blockLoading: true
    }

    Timer {
        running: widget.visible && Desktop.saved.widgetsVisible
        repeat: true
        triggeredOnStart: true
        interval: 2000
        onTriggered: {
            widget.measureProcessor();
            widget.measureMemory();
        }
    }

    ColumnLayout {
        id: content

        anchors {
            fill: parent
            margins: 16
        }
        spacing: 10

        LoadRow {
            title: Icons.processor + "  Processeur"
            load: widget.processorLoad
        }

        LoadRow {
            title: Icons.memory + "  Mémoire"
            load: widget.memoryLoad
        }
    }
}
