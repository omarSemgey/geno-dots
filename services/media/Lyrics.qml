pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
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

    readonly property bool useMusic: !ServicePlayers.hasMedia && ServiceMusic.playing
    readonly property bool hasMedia: useMusic || ServicePlayers.hasMedia
    readonly property bool playing: useMusic ? ServiceMusic.playing : ServicePlayers.isPlaying
    readonly property string title: useMusic ? ServiceMusic.title : ServicePlayers.title
    readonly property string artist: useMusic ? ServiceMusic.artist : ServicePlayers.artist
    readonly property real position: useMusic ? ServiceMusic.position / 1000 : ServicePlayers.position
    readonly property real length: useMusic ? ServiceMusic.duration / 1000 : ServicePlayers.length
    readonly property real reportedLength: useMusic ? ServiceMusic.duration / 1000 : ServicePlayers.stableLength
    readonly property bool isSong: !(reportedLength > maxSongLength)
    readonly property string trackKey: (artist || "") + "|" + (title || "")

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
        return [base + "track_name=" + encodeURIComponent(info.track) + (info.artist ? "&artist_name=" + encodeURIComponent(info.artist) : ""), base + "q=" + encodeURIComponent((info.artist + " " + info.track).trim())];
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
        const pos = position + lead;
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

    Component.onCompleted: loadTimer.restart()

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
