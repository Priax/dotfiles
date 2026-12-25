pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: desktop

    readonly property string home: Quickshell.env("HOME")
    readonly property string scripts: home + "/.config/hypr/scripts"
    readonly property string stateFolder: home + "/.local/state/bureau"
    readonly property string thumbnailFolder: home + "/.cache/bureau/thumbnails"
    readonly property string wallpaperFolder: home + "/Images/wallpapers"
    readonly property string stickerFolder: home + "/Images/autocollants"

    property bool quickSettingsOpen: false
    property bool overviewOpen: false
    property bool shortcutsOpen: false
    property bool appearanceOpen: false
    property string appearanceTab: "wallpapers"

    property bool typing: false
    property bool arranging: false

    readonly property string wallpaperImage: stillImageFile.text().trim()
    readonly property string wallpaperFit: fitModeFile.text().trim()

    readonly property var widgetCatalog: [
        { name: "clock", icon: Icons.clock, title: "Horloge" },
        { name: "calendar", icon: Icons.calendar, title: "Calendrier" },
        { name: "todo", icon: Icons.checked, title: "À faire" },
        { name: "note", icon: Icons.note, title: "Note" },
        { name: "music", icon: Icons.music, title: "Musique" },
        { name: "system", icon: Icons.processor, title: "Système" }
    ]

    property alias saved: savedState

    function toUrl(path) {
        return path ? "file://" + path.split("/").map(encodeURIComponent).join("/") : "";
    }

    function toPath(url) {
        return decodeURIComponent(url.toString()).replace(/^file:\/\//, "");
    }

    function openAppearance(tab) {
        appearanceTab = tab;
        appearanceOpen = true;
    }

    function setWallpaper(...options) {
        Quickshell.execDetached([scripts + "/set-wallpaper.sh", ...options]);
    }

    function toggleWidget(name) {
        const shown = saved.widgets;

        saved.widgets = shown.includes(name) ? shown.filter(n => n !== name) : [...shown, name];
        saved.widgetsVisible = true;
    }

    function saveWidgetPosition(name, x, y) {
        const positions = Object.assign({}, saved.positions);

        positions[name] = { x, y };
        saved.positions = positions;
    }

    function saveWidgetSize(name, width, height) {
        const sizes = Object.assign({}, saved.sizes);

        sizes[name] = { width, height };
        saved.sizes = sizes;
    }

    function resetWidgetSize(name) {
        const sizes = Object.assign({}, saved.sizes);

        delete sizes[name];
        saved.sizes = sizes;
    }

    function pickStickers() {
        stickerPicker.running = true;
    }

    function addSticker(path, x, y) {
        const id = Date.now() + Math.random();

        saved.stickers = [...saved.stickers,
            {
                id,
                path,
                x,
                y,
                size: 220,
                angle: 0
            }
        ];
    }

    function importStickers(paths, x, y) {
        stickerCopy.whenDone = () => {
            paths.forEach((path, i) => {
                const name = path.split("/").pop();
                addSticker(stickerFolder + "/" + name, x + i * 40, y + i * 40);
            });
        };
        stickerCopy.exec(["sh", "-c", 'mkdir -p "$0" && cp -n -t "$0" -- "$@"', stickerFolder, ...paths]);
    }

    Process {
        id: stickerPicker

        readonly property string title: "--title=Ajouter des autocollants"
        readonly property string startFolder: `--filename=${desktop.home}/Images/`
        readonly property string filter: "--file-filter=Images | *.png *.webp *.gif *.svg *.jpg *.jpeg"

        command: ["zenity", "--file-selection", "--multiple", "--separator=\n", title, startFolder, filter]

        stdout: StdioCollector {
            onStreamFinished: {
                const paths = text.split("\n").filter(path => path);

                if (paths.length > 0)
                    desktop.importStickers(paths, 500, 300);
            }
        }
    }

    Process {
        id: stickerCopy

        property var whenDone

        onExited: whenDone()
    }

    FileView {
        id: fitModeFile

        path: desktop.stateFolder + "/fit-mode"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
    }

    FileView {
        id: stillImageFile

        path: desktop.stateFolder + "/still-image"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
    }

    FileView {
        path: desktop.stateFolder + "/desktop.json"
        printErrors: false
        onAdapterUpdated: writeAdapter()

        JsonAdapter {
            id: savedState

            property bool widgetsVisible: true
            property var widgets: ["clock", "todo", "music"]
            property var positions: ({})
            property var sizes: ({})
            property string note
            property var tasks: []
            property var events: []
            property var stickers: []
            property string wallhavenSorting: "toplist"
            property var wallhavenCategories: ["general", "anime"]
        }
    }
}
