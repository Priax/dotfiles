import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import Quickshell.Wayland
import qs
import qs.components

Scope {
    id: popup

    readonly property var speakers: Pipewire.defaultAudioSink?.audio ?? null
    readonly property var microphone: Pipewire.defaultAudioSource?.audio ?? null

    property string icon
    property real level
    property bool ready: false

    function show(newIcon, newLevel) {
        if (!ready || Desktop.quickSettingsOpen)
            return;

        icon = newIcon;
        level = newLevel;
        hideDelay.restart();
    }

    function showSpeakers() {
        show(speakers.muted ? Icons.volumeMuted : Icons.volume, speakers.muted ? 0 : speakers.volume);
    }

    function showMicrophone() {
        show(microphone.muted ? Icons.microphoneMuted : Icons.microphone, microphone.muted ? 0 : microphone.volume);
    }

    PwObjectTracker {
        objects: [Pipewire.defaultAudioSink, Pipewire.defaultAudioSource]
    }

    Timer {
        running: true
        interval: 3000
        onTriggered: popup.ready = true
    }

    Timer {
        id: hideDelay

        interval: 1500
    }

    Connections {
        target: popup.speakers

        function onVolumesChanged() {
            popup.showSpeakers();
        }

        function onMutedChanged() {
            popup.showSpeakers();
        }
    }

    Connections {
        target: popup.microphone

        function onMutedChanged() {
            popup.showMicrophone();
        }
    }

    LazyLoader {
        active: hideDelay.running

        PanelWindow {
            anchors.bottom: true
            margins.bottom: 60
            implicitWidth: 320
            implicitHeight: 56
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            mask: Region {}

            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "level-popup"

            Rectangle {
                anchors.fill: parent
                radius: height / 2
                color: Theme.panel

                Label {
                    id: iconItem

                    anchors {
                        left: parent.left
                        leftMargin: 20
                        verticalCenter: parent.verticalCenter
                    }
                    text: popup.icon
                    color: Theme.accent
                    font.pixelSize: 22
                }

                LevelBar {
                    anchors {
                        left: iconItem.right
                        leftMargin: 14
                        right: percentage.left
                        rightMargin: 14
                        verticalCenter: parent.verticalCenter
                    }
                    value: popup.level
                }

                Label {
                    id: percentage

                    anchors {
                        right: parent.right
                        rightMargin: 20
                        verticalCenter: parent.verticalCenter
                    }
                    width: 44
                    horizontalAlignment: Text.AlignRight
                    text: Math.round(popup.level * 100) + "%"
                    font.pixelSize: 15
                }
            }
        }
    }
}
