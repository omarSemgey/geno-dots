pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

import "../.."

// All clipboard data, parsing, filtering, MIME detection and thumbnail decoding
// live here. The popup only renders `filteredItems` and forwards input.
Singleton {
    id: root

    readonly property var cfg: Config

    readonly property bool visible: ServiceShellState.isOpen("clipboard")
    readonly property string query: ServicePopupController.query("clipboard")
    readonly property int selectedIndex: ServicePopupController.selected("clipboard")
    readonly property int focusToken: ServicePopupController.token("clipboard")

    property bool deleteMode: false
    property var allItems: []
    readonly property var filteredItems: {
        const q = root.query.trim().toLowerCase();
        return q ? root.allItems.filter(i => i.label.toLowerCase().includes(q)) : root.allItems;
    }
    readonly property bool noResults: root.filteredItems.length === 0

    readonly property var binMimes: ({
            png: "image/png",
            jpeg: "image/jpeg",
            jpg: "image/jpeg",
            gif: "image/gif",
            webp: "image/webp",
            svg: "image/svg+xml",
            mp4: "video/mp4",
            webm: "video/webm",
            mkv: "video/x-matroska",
            avi: "video/x-msvideo",
            mov: "video/quicktime",
            mp3: "audio/mpeg",
            ogg: "audio/ogg",
            wav: "audio/wav",
            flac: "audio/flac"
        })
    readonly property var extMimes: ({
            nix: "text/x-nix",
            rs: "text/x-rust",
            c: "text/x-c",
            cpp: "text/x-c++src",
            cxx: "text/x-c++src",
            cc: "text/x-c++src",
            java: "text/x-java",
            py: "text/x-python",
            php: "text/x-php",
            go: "text/x-go",
            lua: "text/x-lua",
            sh: "text/x-shellscript",
            html: "text/html",
            css: "text/css",
            js: "text/javascript",
            ts: "text/typescript",
            json: "application/json",
            xml: "application/xml",
            pdf: "application/pdf",
            zip: "application/zip",
            tar: "application/x-tar",
            "7z": "application/x-7z-compressed",
            rar: "application/x-rar",
            png: "image/png",
            jpg: "image/jpeg",
            jpeg: "image/jpeg",
            gif: "image/gif",
            webp: "image/webp",
            svg: "image/svg+xml",
            mp4: "video/mp4",
            webm: "video/webm",
            mkv: "video/x-matroska",
            avi: "video/x-msvideo",
            mov: "video/quicktime"
        })
    readonly property var imageExts: ({
            "image/png": ".png",
            "image/jpeg": ".jpg",
            "image/webp": ".webp",
            "image/gif": ".gif",
            "image/svg+xml": ".svg"
        })

    // Thumbnail cache: one service-owned worker pool, never a Process per delegate.
    property var thumbnails: ({})
    property var pendingThumbs: ({})
    property var thumbnailQueue: []
    property int thumbnailVersion: 0
    readonly property int thumbnailWorkers: 3

    Component.onCompleted: {
        cliphist.running = true;
        clipboardWatcher.running = true;
    }

    function show() {
        ServiceShellState.show("clipboard");
        root.setDeleteMode(false);
        ServicePopupController.reset("clipboard");
        ServicePopupController.requestFocus("clipboard");
    }

    function close() {
        ServiceShellState.close("clipboard");
        ServicePopupController.clamp("clipboard", root.filteredItems.length);
    }

    function toggle() {
        if (root.visible)
            root.close();
        else
            root.show();
    }

    function setDeleteMode(value) {
        root.deleteMode = !!value;
    }

    function displayText(p) {
        if (p.startsWith("file://")) {
            let path = p.substring(7);
            try {
                path = decodeURIComponent(path);
            } catch (e) {}
            return path.split("/").pop();
        }
        if (p.startsWith("[[ binary data")) {
            return ({
                    image: "Image",
                    video: "Video",
                    audio: "Audio"
                })[root.detectMime(p).split("/")[0]] ?? "Binary data";
        }
        return p.replace(/\s+/g, " ").trim();
    }

    function detectMime(p) {
        if (p.startsWith("[[ binary data")) {
            for (const k in root.binMimes)
                if (p.includes(k))
                    return root.binMimes[k];
        }
        if (p.startsWith("file://"))
            return root.extMimes[p.split(".").pop().toLowerCase()] ?? "directory";
        return /^\d+$/.test(p.trim()) ? "number" : "text/plain";
    }

    function itemIcon(mime) {
        switch (mime) {
        case "image/png":
        case "image/jpeg":
        case "image/webp":
        case "image/gif":
        case "image/svg+xml":
            return "󰋩";
        case "video/mp4":
        case "video/webm":
        case "video/x-matroska":
        case "video/quicktime":
        case "video/x-msvideo":
            return "󰕧";
        case "audio/mpeg":
        case "audio/ogg":
        case "audio/flac":
        case "audio/wav":
            return "󰎈";
        case "text/html":
            return "󰌝";
        case "text/css":
            return "󰌜";
        case "application/javascript":
        case "text/javascript":
            return "󰌞";
        case "application/typescript":
        case "text/typescript":
            return "󰛦";
        case "application/json":
            return "󰘦";
        case "application/xml":
        case "text/xml":
            return "󰗀";
        case "text/x-c":
            return "󰙱";
        case "text/x-c++src":
            return "󰙲";
        case "text/x-java":
            return "󰬷";
        case "text/x-python":
            return "󰌠";
        case "text/x-php":
            return "󰌟";
        case "text/x-rust":
            return "󱘗";
        case "text/x-go":
            return "󰟓";
        case "text/x-shellscript":
            return "󰆍";
        case "text/x-lua":
            return "󰢱";
        case "text/x-nix":
            return "󱄅";
        case "application/pdf":
            return "󰈦";
        case "directory":
            return "󰉋";
        case "application/zip":
        case "application/x-tar":
        case "application/x-7z-compressed":
        case "application/x-rar":
            return "󰗄";
        case "text/plain":
            return "󰉿";
        default:
            return "󰅌";
        }
    }

    function thumbnailPath(item) {
        return root.cfg.paths.clipboardCacheDir + "/" + item.id + (root.imageExts[item.mime] ?? "");
    }

    // Reading `thumbnailVersion` here keeps Image.source bindings updating when
    // a worker finishes, without putting Processes inside the delegate.
    function thumbnailSource(item) {
        const version = root.thumbnailVersion;
        if (!item || !root.thumbnails[item.id])
            return "";
        return "file://" + root.thumbnailPath(item);
    }

    function requestThumbnail(item) {
        if (!item || !item.id || !String(item.mime).startsWith("image/"))
            return;
        const id = String(item.id);
        if (root.thumbnails[id] || root.pendingThumbs[id])
            return;
        root.pendingThumbs[id] = true;
        root.thumbnailQueue.push({
            id: id,
            path: root.cfg.paths.clipboardCacheDir + "/" + id + (root.imageExts[item.mime] ?? "")
        });
        root.pumpThumbnails();
    }

    function pumpThumbnails() {
        for (let i = 0; i < root.thumbnailWorkers && root.thumbnailQueue.length > 0; i++) {
            const worker = thumbPool.objectAt(i);
            if (worker && !worker.busy)
                worker.start(root.thumbnailQueue.shift());
        }
    }

    function finishThumbnail(job, succeeded) {
        if (!job)
            return;
        const pending = Object.assign({}, root.pendingThumbs);
        delete pending[job.id];
        root.pendingThumbs = pending;
        if (succeeded) {
            const done = Object.assign({}, root.thumbnails);
            done[job.id] = true;
            root.thumbnails = done;
            root.thumbnailVersion++;
        }
        root.pumpThumbnails();
    }

    function copyItem(item) {
        if (!item)
            return;
        // Close immediately so the popup doesn't feel laggy; copy runs in background.
        if (root.visible)
            root.close();
        Quickshell.execDetached(["sh", "-c", "cliphist decode \"$1\" | wl-copy", "cliphist-copy", String(item.id)]);
    }

    property string pendingDeleteId: ""

    function deleteItem(item) {
        if (!item || deleteProc.running)
            return;
        const id = String(item.id);
        root.pendingDeleteId = id;
        // Remove by ID immediately so the row vanishes on this frame. The
        // reload after delete confirms the database and restores on failure.
        root.allItems = root.allItems.filter(entry => String(entry.id) !== id);
        if (item.raw && item.raw.length > 0)
            deleteProc.command = ["sh", "-c", "printf '%s\\n' " + ServiceExternalApps.shellQuote(item.raw) + " | cliphist delete"];
        else
            deleteProc.command = ["sh", "-c", `cliphist list | awk -F'\\t' '$1==${id}' | cliphist delete`];
        deleteProc.running = true;
    }

    function activate(item) {
        if (!item)
            return;
        if (root.deleteMode)
            root.deleteItem(item);
        else
            root.copyItem(item);
    }

    function reloadClipboard() {
        if (cliphist.running)
            reloadPending = true;
        else
            cliphist.running = true;
    }

    property bool reloadPending: false



    // The view drops the clicked ID immediately; the database delete runs here
    // and the reload afterwards reconciles. Filtering by ID (never index) keeps
    // a watcher refresh from making a different row appear deleted.
    Process {
        id: deleteProc

        onExited: {
            root.pendingDeleteId = "";
            root.reloadClipboard();
        }
    }

    Timer {
        id: reloadTimer
        interval: root.cfg.clipboard.reloadDelayMs
        onTriggered: root.reloadClipboard()
    }

    Process {
        id: cliphist

        command: ["cliphist", "list"]

        stdout: StdioCollector {
            onStreamFinished: {
                const items = [];
                for (const line of text.split("\n")) {
                    const m = line.match(/^(\d+)\s+(.*)$/);
                    if (m)
                        items.push({
                            id: m[1],
                            raw: line,
                            text: m[2],
                            label: root.displayText(m[2]),
                            mime: root.detectMime(m[2])
                        });
                }
                root.allItems = items;
                ServicePopupController.clamp("clipboard", root.filteredItems.length);
            }
        }

        onExited: if (root.reloadPending) {
            root.reloadPending = false;
            cliphist.running = true;
        }
    }

    Process {
        id: clipboardWatcher

        // SplitParser needs newline-terminated input; without it the watcher
        // never emitted and copied items stayed missing until a manual reload.
        command: ["wl-paste", "--watch", "sh", "-c", "printf 'x\\n'"]

        stdout: SplitParser {
            onRead: () => reloadTimer.restart()
        }
    }

    Instantiator {
        id: thumbPool

        model: root.thumbnailWorkers

        delegate: Process {
            id: thumbWorker

            property var job: null
            readonly property bool busy: job !== null

            function start(j) {
                job = j;
                const dir = root.cfg.paths.clipboardCacheDir;
                const command = "mkdir -p -- " + ServiceExternalApps.shellQuote(dir)
                    + " && p=" + ServiceExternalApps.shellQuote(j.path)
                    + " && tmp=\"$p.tmp\" && trap 'rm -f -- \"$tmp\"' EXIT"
                    + " && { [ -s \"$p\" ] || { cliphist decode " + ServiceExternalApps.shellQuote(j.id)
                    + " > \"$tmp\" && mv -- \"$tmp\" \"$p\"; }; }";
                exec(["sh", "-c", command]);
            }

            onExited: exitCode => {
                const finished = job;
                job = null;
                root.finishThumbnail(finished, exitCode === 0);
            }
        }
    }

    IpcHandler {
        target: "clipboard"

        function toggle() {
            root.toggle();
        }
    }
}
