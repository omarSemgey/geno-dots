pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import QtQml.WorkerScript
import "../.."

// Network I/O stays here. LRC parsing, title normalisation and LRCLIB result
// matching happen in workers/lyricsWorker.js before the panel is ever opened.
Singleton {
    id: root

    readonly property real maxSongLength: 360
    readonly property real maxDurationDiff: 10
    readonly property real lead: 0
    readonly property string workerDir: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/quickshell/workers"

    signal checked

    // Our own player knows its file and position exactly, so never guess them from MPRIS titles.
    readonly property bool useMusic: ServiceMusic.hasTrack && (ServiceMusic.playing || ServiceNowPlayingSession.fromMusic || (!ServicePlayers.isPlaying && (ServiceMusic.windowVisible || !ServicePlayers.hasMedia)))
    readonly property bool hasMedia: useMusic || ServicePlayers.hasMedia
    readonly property bool playing: useMusic ? ServiceMusic.playing : ServicePlayers.isPlaying
    readonly property string title: useMusic ? ServiceMusic.title : ServicePlayers.title
    readonly property string artist: useMusic ? ServiceMusic.artist : ServicePlayers.artist
    readonly property real position: useMusic ? ServiceMusic.position / 1000 : ServicePlayers.position
    readonly property real length: useMusic ? ServiceMusic.duration / 1000 : ServicePlayers.length
    readonly property real reportedLength: useMusic ? ServiceMusic.duration / 1000 : ServicePlayers.stableLength
    readonly property bool isSong: !(reportedLength > maxSongLength)
    readonly property string trackKey: (artist || "") + "|" + (title || "")

// Set when the playing song is a file in ~/Music, so its .lrc file can win.
    readonly property string localPath: {
        const t = ServiceMusic.current;
        if (!t)
            return "";
        const same = s => String(s || "").toLowerCase().replace(/\.(opus|mp3|m4a|flac|ogg)$/, "").trim();
        const file = t.path.split("/").pop();
        return useMusic || same(title) === same(t.title) || same(title) === same(file) ? t.path : "";
    }

// Per-song timing in seconds: positive shows lines later, negative earlier.
    property var offsets: ({})
    readonly property real offset: offsets[localPath] || 0
    onOffsetChanged: {
        updateLine();
        checked();
    }

    FileView {
        id: offsetFile
        path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/quickshell-player/offsets.json"
        blockLoading: true
        printErrors: false
    }

    // Songs whose automatic lyrics were removed. Saved .lrc files still show.
    readonly property string stateDir: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/quickshell-player"
    property var hidden: ({})

    FileView {
        id: hiddenFile
        path: root.stateDir + "/hidden-lyrics.json"
        blockLoading: true
        printErrors: false
    }

    function loadHidden() {
        try {
            hidden = JSON.parse(hiddenFile.text());
        } catch (e) {
            hidden = {};
        }
    }

    function setHidden(path, value) {
        const next = Object.assign({}, hidden);
        if (value)
            next[path] = true;
        else
            delete next[path];
        hidden = next;
        hiddenFile.setText(JSON.stringify(next));
        reload();
    }

    function loadOffsets() {
        offsetFile.reload();
        offsetFile.waitForJob();
        try {
            offsets = JSON.parse(offsetFile.text());
        } catch (e) {
            offsets = {};
        }
    }

    onLocalPathChanged: if (localPath)
        loadTimer.restart()

    FileView {
        id: sidecar
        blockLoading: true
        printErrors: false
    }

    // Timestamped LRC is used as is; plain text is spread evenly over the song.
    function parseLocal(text) {
        const timed = [];
        const plain = [];
        for (const raw of text.split("\n")) {
            const words = raw.replace(/\[[^\]]*\]/g, "").trim();
            const re = /\[(\d+):(\d+(?:\.\d+)?)\]/g;
            let m;
            let stamped = false;
            while ((m = re.exec(raw)) !== null) {
                timed.push({ t: Number(m[1]) * 60 + Number(m[2]), text: words });
                stamped = true;
            }
            if (!stamped && words)
                plain.push(words);
        }
        if (timed.length)
            return timed.sort((a, b) => a.t - b.t);
        const step = (length > 0 ? length : 180) / Math.max(1, plain.length);
        return plain.map((words, i) => ({ t: i * step, text: words }));
    }

    function localLines() {
        if (!localPath)
            return [];
        sidecar.path = localPath.replace(/\.[^.\/]*$/, ".lrc");
        sidecar.reload();
        sidecar.waitForJob();
        return parseLocal(sidecar.text());
    }

    function reload() {
        cache = {};
        clear();
        loadedKey = "";
        loadTimer.restart();
    }

    property var lines: []
    property int lineIndex: -1
    property var cache: ({})
    property string loadedKey: ""
    property int lengthRetries: 0
    property int networkRetries: 0
    property real pickedDuration: 0
    property bool searching: false
    property var retryArgs: null
    property var searchArgs: null
    property int workerRequestId: 0
    readonly property bool hasLyrics: lines.length > 0 && hasMedia && isSong

    function log(msg) {
    }

    function urlsFor(info) {
        const base = "https://lrclib.net/api/search?";
        const enc = encodeURIComponent;
        const exact = info.candidates.filter(c => c.artist).map(c => base + "track_name=" + enc(c.track) + "&artist_name=" + enc(c.artist));
        const loose = info.candidates.map(c => base + "q=" + enc(c.track));
        return [...new Set(exact.slice(0, 3).concat(loose))].slice(0, 6);
    }

    function applyLines(result, duration) {
        lines = result;
        if (duration > 0 && !useMusic)
            ServicePlayers.lengthHint = duration;
        updateLine();
    }

    function clear() {
        searching = false;
        lines = [];
        lineIndex = -1;
        retryArgs = null;
        searchArgs = null;
    }

    function updateLine() {
        if (lines.length === 0) {
            lineIndex = -1;
            return;
        }
        const pos = position + lead - offset;
        let i = -1;
        for (let k = 0; k < lines.length; k++) {
            if (lines[k].t <= pos)
                i = k;
            else
                break;
        }
        if (i !== lineIndex)
            lineIndex = i;
    }

    WorkerScript {
        id: lyricsWorker
        source: root.workerDir + "/lyricsWorker.js"

        onMessage: message => {
            if (message.key !== root.loadedKey || !root.searchArgs)
                return;
            if (message.kind === "prepared") {
                root.search(root.urlsFor(message.info), 0, message.key, message.info, root.searchArgs.trackLength);
                return;
            }

            if (message.kind !== "picked")
                return;
            root.pickedDuration = message.duration || 0;
            if (message.lines && message.lines.length > 0) {
                root.cache = Object.assign({}, root.cache, {
                    [message.key]: {
                        lines: message.lines,
                        duration: root.pickedDuration
                    }
                });
                root.searching = false;
                root.applyLines(message.lines, root.pickedDuration);
                return;
            }

            const args = root.searchArgs;
            root.search(args.urls, args.idx + 1, args.key, args.info, args.trackLength);
        }
    }

    function search(urls, idx, key, info, trackLength) {
        if (key !== loadedKey)
            return;
        root.searchArgs = {
            urls: urls,
            idx: idx,
            key: key,
            info: info,
            trackLength: trackLength
        };

        if (idx >= urls.length) {
            searching = false;
            return;
        }

        const xhr = new XMLHttpRequest();
        xhr.onreadystatechange = () => {
            if (xhr.readyState !== XMLHttpRequest.DONE)
                return;
            if (key !== root.loadedKey)
                return;
            if (xhr.status === 0 || xhr.status >= 500) {
                if (root.networkRetries < 3) {
                    root.networkRetries++;
                    root.retryArgs = {
                        urls: urls,
                        idx: idx,
                        key: key,
                        info: info,
                        trackLength: trackLength
                    };
                    retryTimer.restart();
                } else {
                    root.searching = false;
                }
                return;
            }

            if (xhr.status !== 200) {
                const args = root.searchArgs;
                root.search(args.urls, args.idx + 1, args.key, args.info, args.trackLength);
                return;
            }

            lyricsWorker.sendMessage({
                kind: "pick",
                requestId: ++root.workerRequestId,
                key: key,
                responseText: xhr.responseText,
                info: info,
                trackLength: trackLength,
                maxSongLength: root.maxSongLength,
                maxDurationDiff: root.maxDurationDiff
            });
        };
        xhr.open("GET", urls[idx]);
        xhr.send();
    }

    function loadLyrics() {
        const key = trackKey;

        if (!title || !isSong) {
            loadedKey = "";
            clear();
            return;
        }

        if (!(length > 0) && lengthRetries < 5) {
            lengthRetries++;
            loadTimer.restart();
            return;
        }

        lengthRetries = 0;
        networkRetries = 0;
        searching = true;
        loadedKey = key;
        lines = [];
        lineIndex = -1;
        retryArgs = null;
        const own = localLines();
        if (own.length) {
            searching = false;
            searchArgs = null;
            applyLines(own, 0);
            return;
        }
        if (localPath && hidden[localPath]) {
            searching = false;
            searchArgs = null;
            return;
        }
        if (cache[key] !== undefined) {
            applyLines(cache[key].lines, cache[key].duration);
            return;
        }

        searchArgs = {
            urls: [],
            idx: 0,
            key: key,
            info: null,
            trackLength: length
        };
        lyricsWorker.sendMessage({
            kind: "prepare",
            requestId: ++root.workerRequestId,
            key: key,
            title: title || "",
            artist: artist || ""
        });
    }

    onTrackKeyChanged: {
        lengthRetries = 0;
        networkRetries = 0;
        clear();
        loadTimer.restart();
    }

    onIsSongChanged: if (!isSong)
        clear()

    Component.onCompleted: {
        Quickshell.execDetached(["mkdir", "-p", root.stateDir]);
        loadOffsets();
        loadHidden();
        loadTimer.restart();
    }

    Timer {
        id: loadTimer
        interval: Config.services.polling.lyricsLoad
        onTriggered: root.loadLyrics()
    }

    Timer {
        interval: Config.services.polling.lyricsPoll
        repeat: true
        running: root.playing && root.title !== "" && root.isSong
        onTriggered: {
            if (root.lines.length === 0) {
                if (!root.searching && !loadTimer.running && !retryTimer.running)
                    root.loadLyrics();
            } else {
                root.updateLine();
                root.checked();
            }
        }
    }

    Timer {
        id: retryTimer
        interval: Config.services.polling.lyricsRetry
        onTriggered: if (root.retryArgs !== null && root.retryArgs.key === root.loadedKey)
            root.search(root.retryArgs.urls, root.retryArgs.idx, root.retryArgs.key, root.retryArgs.info, root.retryArgs.trackLength)
    }

    Connections {
        target: ServicePlayers
        function onPositionChanged() {
            root.updateLine();
        }
    }
    Connections {
        target: ServiceMusic
        function onPositionChanged() {
            if (root.useMusic)
                root.updateLine();
        }
    }
}
