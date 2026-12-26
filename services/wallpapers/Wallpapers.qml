pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import QtQml.WorkerScript
import "../.."

// The single folder model and search index for wallpapers. The picker reads the
// already filtered `items`; it never walks the folder or filters when opened.
Singleton {
    id: root

    // Directory comes from paths.json / user.json and reloads live.
    property url wallpaperDirectory: "file://" + Config.paths.wallpapersDir
    readonly property list<string> extensions: ["jpg", "jpeg", "png", "webp", "avif", "bmp", "svg"]
    readonly property string workerDir: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/quickshell/workers"

    property alias folderModel: folderModel

    readonly property string query: ServicePopupController.query("wallpaper")
    property var entries: []
    property var items: []
    readonly property int count: root.items.length

    property int searchRequestId: 0

    signal wallpaperSelected(string path)

    function buildEntries() {
        const out = [];
        for (let i = 0; i < folderModel.count; i++)
            out.push({
                name: folderModel.get(i, "fileName"),
                path: folderModel.get(i, "filePath")
            });
        root.entries = out;
        root.filter();
    }

    function filter() {
        root.searchRequestId++;
        if (!root.query) {
            root.items = root.entries;
            root.clampSelection();
            return;
        }
        const requestId = root.searchRequestId;
        searchWorker.sendMessage({
            requestId: requestId,
            query: root.query,
            entries: root.entries
        });
    }

    function setQuery(text) {
        ServicePopupController.setQuery("wallpaper", text);
    }
    function clampSelection() {
        ServicePopupController.clamp("wallpaper", root.count);
    }
    function itemAt(index) {
        return index >= 0 && index < root.items.length ? root.items[index] : null;
    }

    function select(path) {
        if (!path || path.length === 0)
            return;
        wallpaperSelected(path);
    }

    onQueryChanged: root.filter()

    Component.onCompleted: root.buildEntries()

    WorkerScript {
        id: searchWorker
        source: root.workerDir + "/wallpaperSearchWorker.js"

        onMessage: message => {
            if (message.requestId !== root.searchRequestId)
                return;
            root.items = message.items || [];
            root.clampSelection();
        }
    }

    Connections {
        target: folderModel
        function onCountChanged() {
            root.buildEntries();
        }
    }

    FolderListModel {
        id: folderModel

        folder: root.wallpaperDirectory
        nameFilters: root.extensions.map(ext => `*.${ext}`)
        caseSensitive: false // IMG.JPG too

        showDirs: false
        showDotAndDotDot: false
        showOnlyReadable: true

        sortField: FolderListModel.Name
        sortReversed: false
    }
}
