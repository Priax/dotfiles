import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Mpris
import Quickshell.Widgets
import qs
import qs.components

DesktopWidget {
    id: widget

    readonly property var players: Mpris.players.values
    readonly property var player: players.find(p => p.isPlaying) ?? players[0] ?? null

    widgetName: "music"
    defaultWidth: 380
    defaultHeight: 120
    minimumWidth: 280
    minimumHeight: 100

    RowLayout {
        anchors {
            fill: parent
            margins: 14
        }
        spacing: 14

        ClippingRectangle {
            implicitWidth: Math.min(widget.height - 28, widget.width - 220)
            implicitHeight: implicitWidth
            radius: 16
            color: Theme.raised

            Label {
                anchors.centerIn: parent
                text: Icons.music
                color: Theme.accent
                font.pixelSize: 36
            }

            Image {
                anchors.fill: parent
                asynchronous: true
                sourceSize {
                    width: 512
                    height: 512
                }
                fillMode: Image.PreserveAspectCrop
                source: widget.player?.trackArtUrl ?? ""
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2

            Label {
                Layout.fillWidth: true
                text: widget.player ? widget.player.trackTitle || widget.player.identity : "Rien en lecture"
                elide: Text.ElideRight
                font {
                    pixelSize: 15
                    bold: true
                }
            }

            Label {
                Layout.fillWidth: true
                text: widget.player?.trackArtist ?? ""
                elide: Text.ElideRight
                color: Theme.muted
                font.pixelSize: 13
            }

            RowLayout {
                spacing: 6

                PillButton {
                    label: Icons.skipPrevious
                    enabled: widget.player?.canGoPrevious ?? false
                    onClicked: widget.player.previous()
                }

                PillButton {
                    label: widget.player?.isPlaying ? Icons.pause : Icons.play
                    filled: true
                    enabled: widget.player?.canTogglePlaying ?? false
                    onClicked: widget.player.togglePlaying()
                }

                PillButton {
                    label: Icons.skipNext
                    enabled: widget.player?.canGoNext ?? false
                    onClicked: widget.player.next()
                }
            }
        }
    }
}
