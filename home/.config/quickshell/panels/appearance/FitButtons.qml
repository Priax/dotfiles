import QtQuick.Layouts
import qs
import qs.components

RowLayout {
    PillButton {
        label: "Remplir"
        filled: Desktop.wallpaperFit === "cover"
        onClicked: Desktop.setWallpaper("fit", "cover")
    }

    PillButton {
        label: "Image entière"
        filled: Desktop.wallpaperFit === "contain"
        onClicked: Desktop.setWallpaper("fit", "contain")
    }
}
