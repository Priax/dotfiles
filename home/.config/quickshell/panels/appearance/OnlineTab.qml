import QtQuick
import QtQuick.Layouts
import qs
import qs.components
import qs.services

ColumnLayout {
    id: tab

    required property WallhavenClient client
    property bool accountOpen: false

    property Component toolbar: RowLayout {
        InputField {
            implicitWidth: 320
            placeholder: "Chercher sur Wallhaven"
            text: tab.client.searchText

            onAccepted: {
                tab.accountOpen = false;
                tab.client.search(text.trim());
            }
            onEscaped: Desktop.appearanceOpen = false

            Component.onCompleted: input.forceActiveFocus()
        }

        Item {
            implicitWidth: 24
        }

        FitButtons {}
    }

    function toggleCategory(name) {
        const chosen = Desktop.saved.wallhavenCategories;
        const updated = chosen.includes(name) ? chosen.filter(category => category !== name) : [...chosen, name];

        if (updated.length === 0)
            return;

        Desktop.saved.wallhavenCategories = updated;
        client.search(client.searchText);
    }

    function changeSorting(name) {
        Desktop.saved.wallhavenSorting = name;
        client.search("");
    }

    spacing: 8

    Component.onCompleted: {
        if (client.results.length === 0)
            client.search("");
    }

    RowLayout {
        Repeater {
            model: [
                { name: "toplist", label: "Populaires" },
                { name: "date_added", label: "Récents" },
                { name: "favorites", label: "Plus aimés" },
                { name: "random", label: "Au hasard" }
            ]

            PillButton {
                required property var modelData
                readonly property bool searching: tab.client.searchText || tab.client.openedCollection

                label: modelData.label
                filled: !searching && Desktop.saved.wallhavenSorting === modelData.name
                onClicked: tab.changeSorting(modelData.name)
            }
        }

        Item {
            implicitWidth: 24
        }

        Repeater {
            model: [
                { name: "general", label: "Général" },
                { name: "anime", label: "Anime" },
                { name: "people", label: "Personnes" }
            ]

            PillButton {
                required property var modelData

                label: modelData.label
                enabled: !tab.client.openedCollection
                filled: Desktop.saved.wallhavenCategories.includes(modelData.name)
                onClicked: tab.toggleCategory(modelData.name)
            }
        }

        Item {
            Layout.fillWidth: true
        }

        Repeater {
            model: tab.client.collections

            PillButton {
                required property var modelData

                label: `${Icons.heart}  ${modelData.label} (${modelData.count})`
                filled: tab.client.openedCollection?.id === modelData.id
                onClicked: tab.client.openCollection(modelData)
            }
        }

        PillButton {
            label: Icons.account + "  " + (tab.client.account?.username || "Compte")
            filled: tab.accountOpen
            onClicked: tab.accountOpen = !tab.accountOpen
        }
    }

    ThumbnailGrid {
        Layout.fillWidth: true
        Layout.fillHeight: true
        visible: !tab.accountOpen
        entries: tab.client.results
        emptyMessage: tab.client.resultsMessage
        onChosen: url => Desktop.setWallpaper("download", url)
        onEndReached: tab.client.loadNextPage()
    }

    WallhavenAccountForm {
        Layout.fillWidth: true
        Layout.fillHeight: true
        visible: tab.accountOpen
        client: tab.client
        onFinished: tab.accountOpen = false
    }
}
