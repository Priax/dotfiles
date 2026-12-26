import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Io
import Quickshell.Networking
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import Quickshell.Wayland
import qs
import qs.components

PanelWindow {
    id: panel

    readonly property var speakers: Pipewire.defaultAudioSink?.audio ?? null
    readonly property var microphone: Pipewire.defaultAudioSource?.audio ?? null
    readonly property var bluetooth: Bluetooth.defaultAdapter
    readonly property var wifi: Networking.devices.values.find(device => device.type === DeviceType.Wifi) ?? null
    readonly property bool online: Networking.devices.values.some(device => device.connected)

    property var activeModes: []
    property real brightness: -1
    readonly property bool recording: activeModes.includes("recording")

    function close() {
        Desktop.quickSettingsOpen = false;
    }

    function toggleWith(script) {
        toggleProcess.exec([Desktop.scripts + "/" + script]);
    }

    function closeAndRun(...command) {
        close();
        Quickshell.execDetached(command);
    }

    function runOnceHidden(command) {
        close();
        Quickshell.execDetached(["sh", "-c", "sleep 0.4; exec " + command]);
    }

    function runScriptOnceHidden(script) {
        runOnceHidden(Desktop.scripts + "/" + script);
    }

    function openAppearance(tab) {
        close();
        Desktop.openAppearance(tab);
    }

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quick-settings"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    component ToolButton: Rectangle {
        id: tool

        property string icon
        property string title

        signal clicked

        Layout.fillWidth: true
        Layout.preferredWidth: 1
        implicitHeight: 58
        radius: 16
        color: mouse.containsMouse ? Theme.raised : "transparent"

        Column {
            anchors.centerIn: parent
            spacing: 2

            Label {
                anchors.horizontalCenter: parent.horizontalCenter
                text: tool.icon
                color: Theme.accent
                font.pixelSize: 22
            }

            Label {
                anchors.horizontalCenter: parent.horizontalCenter
                text: tool.title
                font.pixelSize: 11
            }
        }

        MouseArea {
            id: mouse

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: tool.clicked()
        }
    }

    Process {
        id: toggleProcess

        onExited: stateReader.running = true
    }

    Process {
        id: stateReader

        command: ["sh", "-c", `
            makoctl mode | grep -qx do-not-disturb && echo do-not-disturb
            [ "$(hyprctl hyprsunset identity get)" = false ] && echo night-light
            systemctl --user -q is-active keep-awake && echo keep-awake
            pgrep -x wf-recorder >/dev/null && echo recording
            brightnessctl -m -e4 -n2 -c backlight 2>/dev/null | head -1 | cut -d, -f4
        `]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n");
                const percentage = lines.find(line => line.endsWith("%"));

                panel.activeModes = lines;
                panel.brightness = percentage ? parseInt(percentage) / 100 : -1;
            }
        }
    }

    Timer {
        running: true
        repeat: true
        triggeredOnStart: true
        interval: 2000
        onTriggered: stateReader.running = true
    }

    MouseArea {
        anchors.fill: parent
        onClicked: panel.close()
    }

    Rectangle {
        anchors {
            top: parent.top
            right: parent.right
            bottom: parent.bottom
            margins: 10
            topMargin: 4
        }
        width: 420
        radius: 24
        color: Theme.panel
        focus: true

        Keys.onEscapePressed: panel.close()

        transform: Translate {
            NumberAnimation on x {
                from: 440
                to: 0
                duration: 220
                easing.type: Easing.OutCubic
            }
        }

        MouseArea {
            anchors.fill: parent
        }

        ColumnLayout {
            anchors {
                fill: parent
                margins: 16
            }
            spacing: 12

            RowLayout {
                spacing: 2

                Label {
                    Layout.fillWidth: true
                    text: "Options"
                    color: Theme.accent
                    font {
                        pixelSize: 18
                        bold: true
                    }
                }

                PillButton {
                    label: Icons.keyboard
                    onClicked: {
                        panel.close();
                        Desktop.shortcutsOpen = true;
                    }
                }

                PillButton {
                    label: Icons.lock
                    onClicked: panel.closeAndRun("loginctl", "lock-session")
                }

                PillButton {
                    label: Icons.power
                    onClicked: panel.closeAndRun(Desktop.scripts + "/session-menu.sh")
                }

                PillButton {
                    label: Icons.close
                    onClicked: panel.close()
                }
            }

            GridLayout {
                visible: !history.expanded
                columns: 2
                rowSpacing: 8
                columnSpacing: 8

                ToggleTile {
                    readonly property string wifiName: panel.wifi?.networks.values.find(n => n.connected)?.name ?? ""

                    icon: panel.wifi ? (active ? Icons.wifi : Icons.wifiOff) : Icons.ethernet
                    title: panel.wifi ? "Wi-Fi" : "Réseau"
                    detail: {
                        if (!panel.wifi)
                            return active ? "Connecté par câble" : "Hors ligne";
                        if (!active)
                            return "Coupé";
                        return wifiName || (panel.online ? "Câble branché" : "Non connecté");
                    }
                    active: panel.wifi ? Networking.wifiEnabled : panel.online
                    hasSettings: true
                    onClicked: {
                        if (panel.wifi)
                            Networking.wifiEnabled = !Networking.wifiEnabled;
                        else
                            settingsClicked();
                    }
                    onSettingsClicked: panel.closeAndRun("kitty", "--class", "network-settings", "nmtui")
                }

                ToggleTile {
                    readonly property var device: panel.bluetooth?.devices.values.find(d => d.connected) ?? null

                    enabled: panel.bluetooth !== null
                    icon: active ? Icons.bluetooth : Icons.bluetoothOff
                    title: "Bluetooth"
                    detail: {
                        if (!enabled)
                            return "Absent";
                        return device?.name ?? (active ? "Activé" : "Coupé");
                    }
                    active: panel.bluetooth?.enabled ?? false
                    hasSettings: true
                    onClicked: panel.bluetooth.enabled = !panel.bluetooth.enabled
                    onSettingsClicked: panel.closeAndRun("blueman-manager")
                }

                ToggleTile {
                    icon: active ? Icons.notificationsOff : Icons.notifications
                    title: "Ne pas déranger"
                    detail: active ? "Sauf les urgentes" : "Coupé"
                    active: panel.activeModes.includes("do-not-disturb")
                    onClicked: panel.toggleWith("toggle-do-not-disturb.sh")
                }

                ToggleTile {
                    icon: Icons.nightLight
                    title: "Lumière douce"
                    detail: active ? "Activée" : "Coupée"
                    active: panel.activeModes.includes("night-light")
                    onClicked: panel.toggleWith("toggle-night-light.sh")
                }

                ToggleTile {
                    icon: active ? Icons.keepAwake : Icons.keepAwakeOff
                    title: "Rester allumé"
                    detail: active ? "Pas de veille" : "Coupé"
                    active: panel.activeModes.includes("keep-awake")
                    onClicked: panel.toggleWith("toggle-keep-awake.sh")
                }

                ToggleTile {
                    readonly property var allProfiles: [
                        { value: PowerProfile.PowerSaver, icon: Icons.powerSaver, name: "Économie" },
                        { value: PowerProfile.Balanced, icon: Icons.powerBalanced, name: "Équilibré" },
                        { value: PowerProfile.Performance, icon: Icons.powerPerformance, name: "Performance" }
                    ]
                    readonly property var profiles: allProfiles.slice(0, PowerProfiles.hasPerformanceProfile ? 3 : 2)
                    readonly property int current: profiles.findIndex(profile => profile.value === PowerProfiles.profile)

                    icon: profiles[current]?.icon ?? Icons.powerBalanced
                    title: "Énergie"
                    detail: profiles[current]?.name ?? ""
                    active: PowerProfiles.profile !== PowerProfile.Balanced
                    onClicked: PowerProfiles.profile = profiles[(current + 1) % profiles.length].value
                }

                ToggleTile {
                    enabled: panel.microphone !== null
                    icon: active ? Icons.microphone : Icons.microphoneMuted
                    title: "Micro"
                    detail: {
                        if (!enabled)
                            return "Absent";
                        return active ? "Ouvert" : "Coupé";
                    }
                    active: panel.microphone ? !panel.microphone.muted : false
                    onClicked: panel.microphone.muted = !panel.microphone.muted
                }

                ToggleTile {
                    icon: Icons.widgets
                    title: "Widgets"
                    detail: active ? "Affichés" : "Cachés"
                    active: Desktop.saved.widgetsVisible
                    hasSettings: true
                    onClicked: Desktop.saved.widgetsVisible = !Desktop.saved.widgetsVisible
                    onSettingsClicked: panel.openAppearance("widgets")
                }
            }

            IconSlider {
                visible: panel.speakers !== null && !history.expanded
                icon: panel.speakers?.muted ? Icons.volumeMuted : Icons.volume
                value: panel.speakers && !panel.speakers.muted ? panel.speakers.volume : 0
                onIconClicked: panel.speakers.muted = !panel.speakers.muted
                onMoved: value => {
                    panel.speakers.muted = false;
                    panel.speakers.volume = value;
                }
            }

            IconSlider {
                visible: panel.brightness >= 0 && !history.expanded
                icon: Icons.brightness
                value: panel.brightness
                onMoved: value => {
                    panel.brightness = value;
                    Quickshell.execDetached(["brightnessctl", "-q", "-e4", "-n2", "set", Math.round(value * 100) + "%"]);
                }
            }

            GridLayout {
                visible: !history.expanded
                columns: 4
                rowSpacing: 8
                columnSpacing: 8

                ToolButton {
                    icon: Icons.capture
                    title: "Capturer"
                    onClicked: panel.runScriptOnceHidden("take-screenshot.sh region")
                }

                ToolButton {
                    icon: Icons.annotate
                    title: "Annoter"
                    onClicked: panel.runScriptOnceHidden("take-screenshot.sh annotate")
                }

                ToolButton {
                    icon: panel.recording ? Icons.stopRecording : Icons.record
                    title: panel.recording ? "Arrêter" : "Filmer"
                    onClicked: panel.runScriptOnceHidden("record-screen.sh")
                }

                ToolButton {
                    icon: Icons.scanText
                    title: "Texte, QR"
                    onClicked: panel.runScriptOnceHidden("copy-text-from-screen.sh")
                }

                ToolButton {
                    icon: Icons.colorPicker
                    title: "Pipette"
                    onClicked: panel.runOnceHidden("hyprpicker -a -n")
                }

                ToolButton {
                    icon: Icons.search
                    title: "Google"
                    onClicked: panel.runScriptOnceHidden("search-image-online.sh")
                }

                ToolButton {
                    icon: Icons.clipboard
                    title: "Copies"
                    onClicked: panel.runScriptOnceHidden("clipboard-history.sh")
                }

                ToolButton {
                    icon: Icons.monitors
                    title: "Écrans"
                    onClicked: panel.runScriptOnceHidden("choose-monitor-layout.sh")
                }

                ToolButton {
                    icon: Icons.changeWallpaper
                    title: "Fonds"
                    onClicked: panel.openAppearance("wallpapers")
                }

                ToolButton {
                    icon: Icons.shuffle
                    title: "Fond au hasard"
                    onClicked: Desktop.setWallpaper("random")
                }

                ToolButton {
                    icon: Icons.stickers
                    title: "Autocollants"
                    onClicked: panel.openAppearance("stickers")
                }

                ToolButton {
                    icon: Icons.widgets
                    title: "Widgets"
                    onClicked: panel.openAppearance("widgets")
                }
            }

            NotificationHistory {
                id: history

                Layout.fillWidth: true
                Layout.fillHeight: true
            }
        }
    }
}
