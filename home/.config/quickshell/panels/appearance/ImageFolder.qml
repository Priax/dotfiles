import Qt.labs.folderlistmodel

FolderListModel {
    readonly property var paths: listPaths()

    function listPaths() {
        const found = [];

        for (let i = 0; i < count; i++)
            found.push(get(i, "filePath"));

        return found;
    }

    caseSensitive: false
    showDirs: false
}
