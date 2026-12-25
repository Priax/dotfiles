pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    readonly property string fontFamily: "JetBrainsMono Nerd Font"

    readonly property color background: colors.background
    readonly property color raised: colors.raised
    readonly property color text: colors.text
    readonly property color muted: colors.muted
    readonly property color accent: colors.accent
    readonly property color accentText: colors.accentText

    readonly property color panel: Qt.alpha(background, 0.88)
    readonly property color scrim: Qt.alpha(background, 0.6)

    FileView {
        path: Desktop.stateFolder + "/colors.json"
        watchChanges: true
        onFileChanged: reload()

        JsonAdapter {
            id: colors

            property string background: "#fcf8ff"
            property string raised: "#e5deff"
            property string text: "#1c1b20"
            property string muted: "#48464f"
            property string accent: "#5e5791"
            property string accentText: "#ffffff"
        }
    }
}
