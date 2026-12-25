import QtQuick
import qs
import qs.components

ThumbnailGrid {
    id: tab

    property Component toolbar: PillButton {
        label: Icons.add + "  Ajouter"
        filled: true
        onClicked: {
            Desktop.pickStickers();
            Desktop.appearanceOpen = false;
        }
    }

    function toEntry(path) {
        return {
            key: path,
            image: Desktop.toUrl(path)
        };
    }

    entries: folder.paths.map(toEntry)
    emptyMessage: "Cliquer/Déposer une image"
    imageFit: Image.PreserveAspectFit
    onChosen: path => {
        const randomX = Screen.width * (0.3 + Math.random() * 0.4);

        Desktop.addSticker(path, randomX, 300);
    }

    Component.onCompleted: forceActiveFocus()

    ImageFolder {
        id: folder

        folder: Desktop.toUrl(Desktop.stickerFolder)
        nameFilters: ["*.png", "*.webp", "*.gif", "*.svg", "*.jpg", "*.jpeg"]
    }
}
