pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import "../.."

// The thumbnails of the one shared wallpaper folder model. They are built as
// soon as the shell starts, and again when the folder changes. Thumbnail URLs
// carry the build version so a failed image reloads when its file appears.
Singleton {
    id: root

    readonly property url directory: ServiceWallpapers.wallpaperDirectory
    readonly property string dir: ServiceWallpapers.wallpaperDirectory.toString().replace("file://", "")
    readonly property list<string> extensions: ServiceWallpapers.extensions
    readonly property var model: ServiceWallpapers.folderModel

    readonly property string cacheDir: (Quickshell.env("XDG_CACHE_HOME") || Quickshell.env("HOME") + "/.cache") + "/quickshell/wallpapers"

    property bool building: false
    property int version: 0 // goes up whenever a build finished: missing thumbnails can be loaded again

    // Corrupt or unreadable wallpapers are marked here by the views that hit a
    // decode error. Indexes stay untouched so selection and the ±2 preload in
    // the backdrop keep working; only navigation skips these entries.
    property var failedPaths: ({})

    function isFailed(path) {
        return !!path && root.failedPaths[path] === true;
    }
    function markFailed(path) {
        if (!path || root.failedPaths[path])
            return;
        const next = Object.assign({}, root.failedPaths);
        next[path] = true;
        root.failedPaths = next;
    }
    // Transient decode failures (a thumbnail being rewritten, for example) must
    // not stick forever: the next successful load clears the mark.
    function clearFailed(path) {
        if (!path || root.failedPaths[path] !== true)
            return;
        const next = Object.assign({}, root.failedPaths);
        delete next[path];
        root.failedPaths = next;
    }

    function fileUrl(path) {
        return "file://" + path.split("/").map(encodeURIComponent).join("/");
    }
    function thumb(fileName) {
        return root.fileUrl(root.cacheDir + "/thumbs-hq/" + fileName + ".jpg") + "#retry=" + root.version;
    }
    function build() {
        if (!proc.running)
            proc.running = true;
    }

    Component.onCompleted: build()

    Process {
        id: proc
        command: ["nice", "-n", "19", "wallpaper-cache", "thumbs", root.dir]
        onStarted: {
            root.building = true;
            root.failedPaths = ({}); // a rebuilt thumbnail cache may fix old files
        }
        onExited: {
            root.building = false;
            root.version++;
        }
    }

    Connections {
        target: root.model
        function onCountChanged() {
            rebuild.restart();
        }
    }
    Timer {
        id: rebuild
        interval: Config.services.polling.wallpaperThumbs
        onTriggered: root.build()
    }
}
