pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import QtQml.WorkerScript
import "../.."

Singleton {
    id: root

    readonly property string musicDir: Config.paths.musicDir
    readonly property string cacheDir: (Quickshell.env("XDG_CACHE_HOME") || Quickshell.env("HOME") + "/.cache") + "/quickshell-player"
    readonly property string sockPath: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/qs-music.sock"
    readonly property string workerDir: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/quickshell/workers"

    property var tracks: []
    property var byPath: ({})
    property var order: []
    // mpv's real playlist, as reported by IPC. Scripts can change it behind
    // our back, so clicks must be resolved against this, not against `order`.
    property var playlistPaths: []
    property int pos: -1
    // mpv's `path` is the authoritative track identity. A playlist position is
    // only a number in a list that we rewrite on shuffle, so an event carrying
    // the old index can otherwise point the UI at the wrong song.
    property string currentPath: ""
    property bool shuffle: false // short highlight after a shuffle action
    readonly property string listOrder: Config.musicPlayer.listOrder
    readonly property string sortDirection: Config.musicPlayer.sortDirection
    readonly property bool shuffleEnabled: listOrder === "shuffle"
    // path -> modification time, read after each scan.
    property var mtimes: ({})
    property bool repeat: false
    property bool scanning: false
    property bool scanned: false
    property string scanError: ""
    property string scannedDir: ""
    property string scanErrorOutput: ""
    property bool engine: false
    property bool wantEngine: false
    // A previous shell instance can leave an mpv behind with no parent to stop
    // it. It keeps playing (or holds our IPC socket) while this instance's
    // commands go nowhere, which looks like the UI showing the wrong song.
    property bool staleKilled: false
    property string firstPath: ""
    property bool paused: true
    property real position: 0
    property real duration: 0
    property real volume: 0.8
    property var queue: []

    // The cached values fetched on socket connect can arrive after a click has
    // already switched tracks. Only apply them if nothing changed the playlist
    // since that connect, otherwise they overwrite the newly selected track.
    property int playlistChangeToken: 0
    property int connectToken: -1

    // Window state is owned here; the view only renders it. IPC handlers live
    // here too, so opening the player never triggers a library read.
    property bool windowVisible: false
    property string windowScreen: ""

    // Shared search state (also used by other popups) plus the worker-produced
    // id index. The full list is mapped eagerly; filtering never happens in a view.
    readonly property string query: ServicePopupController.query("music")
    readonly property int selected: ServicePopupController.selected("music")
    readonly property int focusToken: ServicePopupController.token("music")
    property var searchIds: []
    property int searchRequestId: 0

    property int scanDone: 0
    property int scanTotal: 0
    property bool scanCancelled: false
    readonly property real scanProgress: root.scanTotal > 0 ? Math.min(1, root.scanDone / root.scanTotal) : (root.scanned ? 1 : 0)

    // Follow the file, not the row, so reordering never flashes another song.
    readonly property int currentIndex: byPath[currentPath] !== undefined ? byPath[currentPath] : (pos >= 0 && pos < order.length ? order[pos] : -1)
    readonly property var current: tracks[currentIndex] || null

    property bool refreshing: false
    property var staged: []
    property var renames: ({})
    property real pendingSeek: -1
    readonly property bool hasTrack: current !== null
    readonly property string title: current ? current.title : ""
    readonly property string artist: current ? current.artist : ""
    readonly property string cover: current ? current.cover : ""
    // Fall back to the live theme; extraction only overrides it once a cover
    // accent has actually been sampled.
    readonly property color accent: current ? ServiceArtAccent.accentFor(current.cover, current.title, ServiceColors.primary ?? Config.palette.accent) : (ServiceColors.primary ?? Config.palette.accent)
    readonly property bool playing: hasTrack && !paused
    readonly property string nextTitle: current && order.length > 1 ? (tracks[order[(pos + 1) % order.length]] || {
            title: ""
        }).title : ""
    readonly property bool canShuffle: true
    readonly property bool canList: true
    readonly property var listTracks: order.map(i => tracks[i])
    readonly property int listIndex: pos >= 0 && pos < order.length ? pos : -1
    readonly property bool canRepeat: true
    readonly property string emptyText: scanning ? `Reading ${root.musicDir}` : (scanError || `No audio files found in ${root.musicDir}`)

    // The unfiltered list follows the actual playback order, so shuffling is
    // visible immediately. Search results keep the worker's ranked order.
    readonly property var searchResults: {
        const ids = root.query ? root.searchIds : root.order;
        const out = [];
        for (let i = 0; i < ids.length; i++) {
            const t = root.tracks[ids[i]];
            if (t)
                out.push({
                    index: ids[i],
                    path: t.path,
                    title: t.title,
                    artist: t.artist,
                    cover: t.cover
                });
        }
        return out;
    }

    // ---------------- startup / library ----------------
    Component.onCompleted: {
        cleanup.running = true;
        root.rescan();
    }

    function rescan() {
        if (scanner.running)
            return;
        const wasEngine = engine;
        engine = false;
        if (wasEngine) {
            staleKilled = false;
            cleanup.running = true;
        }
        queue = [];
        firstPath = "";
        tracks = [];
        byPath = {};
        order = [];
        playlistPaths = [];
        pos = -1;
        currentPath = "";
        playlistChangeToken = 0;
        connectToken = -1;
        paused = true;
        scanning = true;
        scanned = false;
        scanError = "";
        scanErrorOutput = "";
        scanDone = 0;
        scanTotal = 0;
        scanCancelled = false;
        scannedDir = musicDir;
        scanner.running = true;
    }

    // Config loads asynchronously, so the configured folder can arrive after the first scan has started.
    onMusicDirChanged: {
        if (scanner.running)
            scanner.signal(15);
        else if (scannedDir !== "")
            rescan();
    }

// Re-reads the library without touching playback or the current order.
    function refresh() {
        if (scanner.running)
            return;
        if (tracks.length === 0) {
            rescan();
            return;
        }
        staged = [];
        refreshing = true;
        scanning = true;
        scanError = "";
        scanErrorOutput = "";
        scanDone = 0;
        scanTotal = 0;
        scanCancelled = false;
        scannedDir = musicDir;
        scanner.running = true;
    }

    function applyRefresh(found) {
        const list = [...new Map(found.map(t => [t.path, t])).values()];
        const paths = {};
        list.forEach((t, i) => paths[t.path] = i);
        const moved = p => renames[p] || p;
        const kept = order.map(i => moved(tracks[i].path)).filter(p => paths[p] !== undefined);
        const seen = new Set(kept);
        const nextOrder = kept.concat(list.map(t => t.path).filter(p => !seen.has(p))).map(p => paths[p]);
        let cur = moved(currentPath);
        const reload = cur !== currentPath || paths[cur] === undefined;
        const resume = paths[cur] !== undefined ? position : 0;
        if (paths[cur] === undefined)
            cur = list.length ? list[nextOrder[0]].path : "";
        tracks = list;
        byPath = paths;
        order = nextOrder;
        currentPath = cur;
        pos = cur ? nextOrder.indexOf(paths[cur]) : -1;
        renames = {};
        if (!cur)
            engine = false;
        else {
            pendingSeek = reload && engine ? resume : -1;
            rebuildPlaylist(reload);
        }
    }

    // mpv loops its playlist, so a rotation of `order` starting at the current song plays identically.
    function rebuildPlaylist(reload) {
        const p = order.indexOf(byPath[currentPath]);
        if (!engine || p < 0)
            return;
        playlistChangeToken++;
        send(reload ? ["loadfile", currentPath, "replace"] : ["playlist-clear"]);
        for (let i = 1; i < order.length; i++)
            send(["loadfile", tracks[order[(p + i) % order.length]].path, "append"]);
        queuePlaylistSync();
    }

    function moveTrack(from, to) {
        if (from === to || from < 0 || to < 0 || from >= order.length || to >= order.length)
            return;
        const next = order.slice();
        next.splice(to, 0, next.splice(from, 1)[0]);
        order = next;
        pos = next.indexOf(currentIndex);
        rebuildPlaylist(false);
    }

    function fileSaved(oldPath, newPath) {
        renames = Object.assign({}, renames, {
            [oldPath]: newPath
        });
        refresh();
    }

    function cancelScan() {
        if (!scanner.running)
            return;
        scanCancelled = true;
        scanner.signal(15);
    }

    function activate() {
        root.ensureEngine();
    }

    // ---------------- search ----------------
    function filter() {
        if (!root.query) {
            root.searchRequestId++;
            root.searchIds = root.order;
            return;
        }
        const requestId = ++root.searchRequestId;
        const input = [];
        for (let i = 0; i < root.tracks.length; i++) {
            const t = root.tracks[i];
            input.push({
                index: i,
                title: t.title || "",
                artist: t.artist || ""
            });
        }
        searchWorker.sendMessage({
            requestId: requestId,
            query: root.query,
            tracks: input
        });
    }

    function scheduleFilter() {
        if (!filterTimer.running)
            filterTimer.restart();
    }

    function setQuery(text) {
        ServicePopupController.setQuery("music", text);
    }
    function openList() {
        ServicePopupController.reset("music");
        ServicePopupController.requestFocus("music");
    }
    function closeList() {
        ServicePopupController.clamp("music", root.searchResults.length);
    }
    function moveSelection(delta) {
        ServicePopupController.move("music", delta, root.searchResults.length);
    }
    function setSelected(index) {
        ServicePopupController.setSelected("music", index);
    }
    // Results carry track indexes (indexes into `tracks`), not playlist
    // positions. This finds the row for a given track index.
    function indexOfTrackIndex(trackIndex) {
        const results = root.searchResults;
        for (let i = 0; i < results.length; i++)
            if (results[i].index === trackIndex)
                return i;
        return -1;
    }

    onQueryChanged: root.scheduleFilter()

    WorkerScript {
        id: searchWorker
        source: root.workerDir + "/musicSearchWorker.js"

        onMessage: message => {
            if (message.requestId !== root.searchRequestId)
                return;
            root.searchIds = message.ids || [];
        }
    }

    Timer {
        id: filterTimer
        interval: Config.services.polling.musicSocketRetry
        onTriggered: root.filter()
    }

    // ---------------- transport ----------------
    function send(cmd, id) {
        const msg = {
            command: cmd
        };
        if (id !== undefined)
            msg.request_id = id;
        const line = JSON.stringify(msg) + "\n";
        if (sock.connected) {
            sock.write(line);
            sock.flush();
        } else
            queue.push(line);
    }

    function syncOrder() {
        send(["get_property", "playlist"], 7);
    }

    function applyMpvPlaylist(list) {
        const paths = [];
        for (const e of list)
            if (e.filename)
                paths.push(e.filename);
        playlistPaths = paths;
    }

    // Reconcile the UI with the file mpv is actually playing. Deriving `pos`
    // from the path avoids stale playlist-pos events after the playlist has
    // been reshuffled: the same track is always at its current index in `order`.
    function reflectPath(path, resetProgress) {
        if (!path)
            return;
        const trackIndex = byPath[path];
        if (trackIndex === undefined)
            return;
        const p = order.indexOf(trackIndex);
        if (p < 0)
            return;
        const changed = currentPath !== path || pos !== p;
        currentPath = path;
        pos = p;
        // Reordering the playlist with the same file still current must not
        // rewind the progress bar.
        if (resetProgress && changed) {
            position = 0;
            duration = 0;
        }
    }

    // Returns a playable order with `startIndex` first and every other track
    // shuffled behind it. Used both on first open and by the shuffle button.
    function shuffledOrder(startIndex) {
        const rest = [];
        for (let i = 0; i < tracks.length; i++)
            if (i !== startIndex)
                rest.push(i);
        for (let i = rest.length - 1; i > 0; i--) {
            const j = Math.floor(Math.random() * (i + 1));
            const t = rest[i];
            rest[i] = rest[j];
            rest[j] = t;
        }
        return [startIndex].concat(rest);
    }

    function ensureEngine() {
        wantEngine = true;
        if (engine || tracks.length === 0)
            return;
        if (!staleKilled) {
            if (!cleanup.running)
                cleanup.running = true;
            return;
        }
        const sorted = shuffleEnabled ? [] : root.sortedIds();
        const first = shuffleEnabled ? Math.floor(Math.random() * tracks.length) : sorted[0];
        firstPath = tracks[first].path;
        order = shuffleEnabled ? root.shuffledOrder(first) : sorted;

        pos = 0;
        currentPath = firstPath;
        shuffle = false;
        engine = true;
        for (let i = 1; i < order.length; i++)
            send(["loadfile", tracks[order[i]].path, "append"]);
        root.queuePlaylistSync();
    }

    function next() {
        ensureEngine();
        playlistChangeToken++;
        send(["playlist-next"]);
        send(["set_property", "pause", false]);
    }
    function prev() {
        ensureEngine();
        if (position > 4000)
            seek(0);
        else {
            playlistChangeToken++;
            send(["playlist-prev"]);
        }
        send(["set_property", "pause", false]);
    }
    function toggle() {
        if (!hasTrack)
            return;
        ensureEngine();
        send(["cycle", "pause"]);
    }
    function togglePlayback() {
        root.toggle();
    }
    function play() {
        if (!hasTrack)
            return;
        ensureEngine();
        send(["set_property", "pause", false]);
    }
    function seek(ms) {
        send(["set_property", "time-pos", Math.max(0, Math.min(duration, ms)) / 1000]);
    }
    function nudgeVolume(delta) {
        if (!hasTrack)
            return;
        volume = Math.max(0, Math.min(1, volume + Number(delta ?? 0)));
        send(["set_property", "volume", volume * 100]);
    }
    function setVolumeLevel(percent) {
        if (!hasTrack)
            return;
        volume = Math.max(0, Math.min(1, Number(percent ?? 0) / 100));
        send(["set_property", "volume", volume * 100]);
    }
    readonly property int volumeLevel: Math.round(volume * 100)
    function toggleShuffle() {
        ensureEngine();
        if (tracks.length === 0)
            return;
        let cur = pos >= 0 && pos < order.length ? order[pos] : 0;
        if (!playing) {
            const r = Math.floor(Math.random() * tracks.length);
            const p = order.indexOf(r);
            if (p >= 0) {
                send(["playlist-play-index", p]);
                cur = r;
            }
        }
        order = root.shuffledOrder(cur);
        // Pin the UI to the file that will remain current after the clear.
        // Any playlist-pos event from the old order is now meaningless.
        root.reflectPath(tracks[cur].path, true);
        playlistChangeToken++;
        send(["playlist-clear"]);

        // playlist-clear keeps the current file at index 0, so only the rest
        // has to be appended and `order` can be applied as-is.
        for (let i = 1; i < order.length; i++)
            send(["loadfile", tracks[order[i]].path, "append"]);
        root.queuePlaylistSync();
        pos = 0;
        shuffleEnabled = true;
        shuffle = true;
        shuffleFlash.restart();
    }

    Timer {
        id: shuffleFlash
        interval: Config.services.polling.musicShuffleFlash
        onTriggered: root.shuffle = false
    }

    // Debounce playlist refreshes: one reply after a batch of loadfile/clear
    // commands is enough, and it keeps `playlistPaths` usable for click mapping.
    Timer {
        id: playlistSyncTimer
        interval: Config.services.polling.musicSocketRetry
        onTriggered: root.syncOrder()
    }
    function queuePlaylistSync() {
        if (!playlistSyncTimer.running)
            playlistSyncTimer.restart();
    }

    function toggleRepeat() {
        repeat = !repeat;
        send(["set_property", "loop-file", repeat ? "inf" : "no"]);
    }

    // The list/search results identify a track by its index in `tracks`, but
    // mpv needs the position of that file in its own playlist.
    function playTrack(trackIndex) {
        ensureEngine();
        const path = tracks[trackIndex] ? tracks[trackIndex].path : "";
        if (!path)
            return;
        // Resolve against mpv's actual playlist: our local `order` can differ
        // from it after external playlist changes, which made clicks play the
        // wrong file even though the UI then showed that file correctly.
        const p = playlistPaths.indexOf(path);
        // Reflect the choice immediately by filename.
        playlistChangeToken++;
        root.reflectPath(path, true);
        pos = order.indexOf(trackIndex);
        position = 0;
        duration = 0;
        if (p >= 0)
            send(["playlist-play-index", p]);
        else
            send(["loadfile", path, "replace"]);
        send(["set_property", "pause", false]);
        root.queuePlaylistSync();
    }

    function onMpv(line) {
        let m;
        try {
            m = JSON.parse(line);
        } catch (e) {
            return;
        }
        if (m.event === "file-loaded" && root.pendingSeek >= 0) {
            send(["set_property", "time-pos", root.pendingSeek / 1000]);
            root.pendingSeek = -1;
        } else if (m.event === "property-change") {
            if (m.name === "time-pos" && m.data !== null && m.data !== undefined)
                position = m.data * 1000;
            else if (m.name === "duration" && m.data)
                duration = m.data * 1000;
            else if (m.name === "pause")
                paused = m.data === true;
            else if (m.name === "path") {
                root.reflectPath(m.data, true);
                root.queuePlaylistSync();
            }
        } else if (m.request_id === 7 && m.data) {
            root.applyMpvPlaylist(m.data);
        } else if (m.request_id === 11 && m.data !== null && m.data !== undefined) {
            if (root.connectToken === root.playlistChangeToken)
                duration = m.data * 1000;
        } else if (m.request_id === 12 && m.data !== null && m.data !== undefined) {
            if (root.connectToken === root.playlistChangeToken)
                position = m.data * 1000;
        } else if (m.request_id === 13 && m.data !== null && m.data !== undefined) {
            if (root.connectToken === root.playlistChangeToken)
                paused = m.data === true;
        } else if (m.request_id === 15 && typeof m.data === "string") {
            // Cached path from connect. Ignore it if the playlist changed while
            // the socket was opening (a track was picked in the meantime).
            if (root.connectToken === root.playlistChangeToken)
                root.reflectPath(m.data, false);
        }
    }

    // Kill any mpv left over from an older shell before our own starts. The
    // bracket keeps pkill's own command line from matching its pattern.
    Process {
        id: cleanup
        command: ["sh", "-c", "pkill -f -- \"$1\" 2>/dev/null || true; for i in 1 2 3 4 5 6 7 8 9 10; do pgrep -f -- \"$1\" >/dev/null 2>&1 || break; sleep 0.1; done", "music-cleanup", "[i]nput-ipc-server=" + root.sockPath]
        onExited: code => {
            root.staleKilled = true;
            if (root.wantEngine && !root.engine)
                root.ensureEngine();
        }
    }

    Process {
        id: mpv
        running: root.engine
        // autoload would append every other file in ~/Music on each load,
        // duplicating our own playlist and breaking playlist-play-index.
        command: ["mpv", "--no-video", "--no-input-terminal", "--msg-level=all=warn", "--pause=yes", "--loop-playlist=inf", "--keep-open=no", "--force-window=no", "--audio-display=no", "--volume=80", "--script-opts=autoload-disabled=yes", "--input-ipc-server=" + root.sockPath, root.firstPath]
        stdout: SplitParser {}
        stderr: SplitParser {
            onRead: line => console.warn("[mpv] " + line)
        }
        onExited: code => {
            root.engine = false;
            root.connectToken = -1;
            root.paused = true;
        }
    }

    Timer {
        interval: Config.services.polling.musicSocketRetry
        repeat: true
        running: root.engine && !sock.connected
        onTriggered: sock.connected = true
    }

    Socket {
        id: sock
        path: root.sockPath
        parser: SplitParser {
            onRead: line => root.onMpv(line)
        }

        onConnectedChanged: {
            if (!connected)
                return;
            // Flush queued commands first: a track picked while mpv was still
            // starting must be applied before observes report initial state,
            // otherwise the initial playlist-pos event shows the old track.
            for (const line of root.queue)
                write(line);
            root.queue = [];
            if (root.repeat)
                write('{"command":["set_property","loop-file","inf"]}\n');
            write('{"command":["observe_property",1,"time-pos"]}\n');
            write('{"command":["observe_property",2,"duration"]}\n');
            write('{"command":["observe_property",3,"pause"]}\n');
            write('{"command":["observe_property",5,"path"]}\n');
            // observe_property only reports future changes. Ask for the cached
            // values too, otherwise duration stays 0 until the next track and
            // seeking/clamping to duration is stuck on the first open.
            // Remember the playlist generation so a late reply can't undo a
            // track picked after this point.
            root.connectToken = root.playlistChangeToken;
            root.send(["get_property", "path"], 15);
            root.send(["get_property", "duration"], 11);
            root.send(["get_property", "time-pos"], 12);
            root.send(["get_property", "pause"], 13);
            root.syncOrder();
            flush();
        }
    }

    // Low priority, incremental scan. Cached entries are printed immediately,
    // only changed files are probed again. Progress/cancel stay service-owned.
    Process {
        id: scanner
        command: ["music-scan", root.musicDir, root.cacheDir]
        stderr: StdioCollector {
            onStreamFinished: root.scanErrorOutput = text.trim()
        }
        stdout: SplitParser {
            onRead: line => {
                const f = line.split("\t");
                if (f[0] === "progress") {
                    root.scanDone = Number(f[1]) || 0;
                    root.scanTotal = Number(f[2]) || 0;
                    return;
                }
                if (f[0] === "done") {
                    root.scanDone = root.scanTotal;
                    return;
                }
                if (f[0] !== "track" || f.length < 5)
                    return;
                const path = f[1];
                if (!root.refreshing && root.byPath[path] !== undefined)
                    return;
                const t = {
                    path: path,
                    title: f[2],
                    artist: f[3] || "Unknown artist",
                    cover: f[4] ? "file://" + f[4] : ""
                };
                if (root.refreshing) {
                    root.staged.push(t);
                    return;
                }
                const i = root.tracks.length;
                root.tracks = root.tracks.concat([t]);
                root.byPath = Object.assign({}, root.byPath, {
                    [path]: i
                });
                root.order = root.order.concat([i]);
                if (i === 0)
                    root.pos = 0;

                if (root.engine) {
                    root.send(["loadfile", t.path, "append"]);
                    root.queuePlaylistSync();
                }
                // A sorted list only starts once it is complete, so playback begins at its first track.
                else if (root.wantEngine && i === 0 && root.shuffleEnabled) {
                    root.firstPath = t.path;
                    root.currentPath = t.path;
                    root.pos = 0;
                    root.engine = true;
                }
                root.scheduleFilter();
            }
        }
        onExited: code => {
            root.scanning = false;
            if (root.scannedDir !== root.musicDir) {
                root.refreshing = false;
                root.staged = [];
                Qt.callLater(root.rescan);
                return;
            }
            if (code === 0 && !root.scanCancelled) {
                root.scanned = true;
                root.scanError = "";
                if (root.refreshing)
                    root.applyRefresh(root.staged);
            } else if (!root.scanCancelled) {
                root.scanError = "Music scan failed. Check the configured music directory and its permissions.";
                if (root.scanErrorOutput.length > 0)
                    console.warn("Music: scanner failed:", root.scanErrorOutput);
            }
            if (root.refreshing) {
                root.refreshing = false;
                root.staged = [];
            }
            filterTimer.stop();
            root.filter();
            if (code === 0 && !root.scanCancelled)
                mtimeProc.exec(["find", "-L", root.musicDir, "-type", "f", "-printf", "%T@\t%p\n"]);
        }
    }

    Process {
        id: mtimeProc

        stdout: StdioCollector {
            onStreamFinished: {
                const times = {};
                for (const line of text.split("\n")) {
                    const tab = line.indexOf("\t");
                    if (tab > 0)
                        times[line.slice(tab + 1)] = Number(line.slice(0, tab));
                }
                root.mtimes = times;
                root.applyListing();
                if (root.wantEngine && !root.engine)
                    root.ensureEngine();
            }
        }
    }

    // ---------------- ordering ----------------
    function sortedIds() {
        const byName = (a, b) => tracks[a].title.localeCompare(tracks[b].title);
        const byTime = (a, b) => (mtimes[tracks[a].path] ?? 0) - (mtimes[tracks[b].path] ?? 0) || byName(a, b);
        const ids = tracks.map((_, i) => i).sort(listOrder === "modified" ? byTime : byName);
        return sortDirection === "descending" ? ids.reverse() : ids;
    }

    // Rebuilds the list in the configured order. The current track keeps playing.
    function applyListing() {
        if (tracks.length === 0)
            return;
        const current = byPath[currentPath];
        const first = current ?? Math.floor(Math.random() * tracks.length);
        order = shuffleEnabled ? shuffledOrder(first) : sortedIds();
        pos = current === undefined ? -1 : order.indexOf(current);
        rebuildPlaylist(false);
        filter();
    }

    onListOrderChanged: if (scanned && !scanning)
        applyListing()
    onSortDirectionChanged: if (scanned && !scanning && !shuffleEnabled)
        applyListing()

    // ---------------- IPC ----------------
    IpcHandler {
        target: "music"

        function toggle(): void {
            root.toggleWindow();
        }
        function toggleHere(): void {
            root.toggleWindowHere();
        }
        function show(screen: string): void {
            root.showWindow(screen);
        }
        function hide(): void {
            root.hideWindow();
        }
        function playpause(): void {
            root.toggle();
        }
        function next(): void {
            root.next();
        }
        function prev(): void {
            root.prev();
        }
        function shuffle(): void {
            root.toggleShuffle();
        }
        function rescan(): void {
            root.refresh();
        }
    }

    function showWindow(name) {
        windowScreen = name || ServiceScreens.otherScreenName();
        windowVisible = true;
    }
    function hideWindow() {
        windowVisible = false;
    }
    function toggleWindow() {
        const wasShown = windowVisible;
        windowVisible = !wasShown;
        if (!wasShown) {
            windowScreen = ServiceScreens.otherScreenName();
            root.play();
        }
    }
    function toggleWindowHere() {
        const wasShown = windowVisible;
        windowVisible = !wasShown;
        if (!wasShown) {
            windowScreen = ServiceScreens.screenUnderCursor()?.name || ServiceScreens.focusedScreen?.name || "";
            root.play();
        }
    }
}
