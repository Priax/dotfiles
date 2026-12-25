import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import qs
import qs.components

ThumbnailGrid {
    id: tab

    property Component toolbar: RowLayout {
        FitButtons {}

        Item {
            implicitWidth: 24
        }

        PillButton {
            label: Icons.shuffle + "  Au hasard"
            filled: true
            onClicked: Desktop.setWallpaper("random")
        }
    }

    function toEntry(path) {
        if (!/\.(gif|mp4|webm|mkv)$/i.test(path))
            return {
                key: path,
                image: Desktop.toUrl(path)
            };

        const thumbnail = `${Desktop.thumbnailFolder}/${path.split("/").pop()}.jpg`;

        return {
            key: path,
            image: thumbnailMaker.running ? "" : Desktop.toUrl(thumbnail),
            caption: Icons.play
        };
    }

    entries: folder.paths.map(toEntry)
    emptyMessage: "Aucune image dans ~/Images/wallpapers"
    onChosen: path => Desktop.setWallpaper(path)

    Component.onCompleted: forceActiveFocus()

    ImageFolder {
        id: folder

        folder: Desktop.toUrl(Desktop.wallpaperFolder)
        nameFilters: ["*.jpg", "*.jpeg", "*.png", "*.webp", "*.gif", "*.mp4", "*.webm", "*.mkv"]
    }

    Process {
        id: thumbnailMaker

        running: true
        command: [Desktop.scripts + "/set-wallpaper.sh", "thumbnails"]
    }
}
