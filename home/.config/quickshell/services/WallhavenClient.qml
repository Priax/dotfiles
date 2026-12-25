import QtQuick
import Quickshell
import Quickshell.Io
import qs

Scope {
    id: client

    readonly property string api: "https://wallhaven.cc/api/v1"
    readonly property string accountPath: Desktop.stateFolder + "/wallhaven.json"

    property var account: null
    property var collections: []
    property string accountMessage: ""

    property string searchText: ""
    property var openedCollection: null
    property var results: []
    property string resultsMessage: ""
    property int page: 0
    property bool hasMorePages: true
    property bool loading: false
    property string randomSeed: ""
    property int latestRequest: 0

    function request(path, parameters, apiKey, whenDone) {
        const query = Object.entries(parameters).map(([name, value]) => name + "=" + encodeURIComponent(value)).join("&");
        const http = new XMLHttpRequest();

        http.onreadystatechange = () => {
            if (http.readyState !== XMLHttpRequest.DONE)
                return;

            whenDone(http.status, http.status === 200 ? JSON.parse(http.responseText) : null);
        };
        http.open("GET", `${api}/${path}?${query}`);

        if (apiKey)
            http.setRequestHeader("X-API-Key", apiKey);

        http.send();
    }

    function toFlags(choices, chosen) {
        return choices.map(choice => chosen.includes(choice) ? "1" : "0").join("");
    }

    function errorMessage(status) {
        switch (status) {
        case 401:
            return "Wallhaven n'a pas pu valider cette clef";
        case 404:
            return "Introuvable: vérifiez votre pseudo et réessayez";
        case 429:
            return "Trop de recherches, réessayez dans une minute";
        default:
            return "Wallhaven ne répond pas";
        }
    }

    function searchParameters() {
        const sorting = searchText ? "relevance" : Desktop.saved.wallhavenSorting;
        const parameters = {
            ratios: "landscape",
            atleast: "1920x1080",
            categories: toFlags(["general", "anime", "people"], Desktop.saved.wallhavenCategories),
            sorting
        };

        if (searchText)
            parameters.q = searchText;
        if (sorting === "toplist")
            parameters.topRange = "1M";
        if (sorting === "random" && randomSeed)
            parameters.seed = randomSeed;

        return parameters;
    }

    function toEntry(wallpaper) {
        return {
            key: wallpaper.path,
            image: wallpaper.thumbs.small,
            caption: wallpaper.resolution
        };
    }

    function loadPage(number) {
        const collection = openedCollection;
        const path = collection ? `collections/${encodeURIComponent(account.username)}/${collection.id}` : "search";
        const parameters = collection ? {} : searchParameters();
        const requestNumber = ++latestRequest;

        parameters.page = number;
        parameters.purity = toFlags(["sfw", "sketchy", "nsfw"], account?.purity ?? ["sfw"]);
        loading = true;

        request(path, parameters, account?.apiKey, (status, response) => {
            if (requestNumber !== latestRequest)
                return;

            loading = false;

            if (status !== 200) {
                hasMorePages = false;
                resultsMessage = errorMessage(status);
                return;
            }

            page = number;
            hasMorePages = response.meta.current_page < response.meta.last_page;
            randomSeed = response.meta.seed ?? "";
            results = [...results, ...response.data.map(toEntry)];
            resultsMessage = results.length > 0 ? "" : "Aucun résultat";
        });
    }

    function restart() {
        results = [];
        resultsMessage = "Recherche…";
        randomSeed = "";
        loadPage(1);
    }

    function search(text) {
        searchText = text;
        openedCollection = null;
        restart();
    }

    function openCollection(collection) {
        openedCollection = collection;
        restart();
    }

    function loadNextPage() {
        if (!loading && hasMorePages)
            loadPage(page + 1);
    }

    function loadCollections() {
        collections = [];

        if (!account?.username)
            return;

        request("collections", {}, account.apiKey, (status, response) => {
            if (status === 200)
                collections = response.data;
        });
    }

    function connect(username, apiKey) {
        accountMessage = "Connexion…";

        request("settings", {}, apiKey, (status, response) => {
            if (status !== 200) {
                accountMessage = errorMessage(status === 404 ? 401 : status);
                return;
            }

            accountMessage = "";
            account = { username, apiKey, purity: response.data.purity };
            accountWriter.save(account);
            loadCollections();
            search(searchText);
        });
    }

    function disconnect() {
        account = null;
        collections = [];
        Quickshell.execDetached(["rm", "-f", accountPath]);
        search(searchText);
    }

    Process {
        id: accountWriter

        property string content

        function save(account) {
            content = JSON.stringify(account);
            stdinEnabled = true;
            running = true;
        }

        command: ["sh", "-c", 'umask 077 && cat > "$0"', client.accountPath]

        onStarted: {
            write(content);
            stdinEnabled = false;
        }
    }

    FileView {
        id: accountFile

        path: client.accountPath
        blockLoading: true
        printErrors: false
    }

    Component.onCompleted: {
        const content = accountFile.text();

        if (content) {
            account = JSON.parse(content);
            loadCollections();
        }
    }
}
