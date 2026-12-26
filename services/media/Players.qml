pragma Singleton

import QtQuick 6.10
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import "../.."

Singleton {
    id: root

    signal userAction

    property bool jsonReady: false
    property string playerName: ""
    property string jsonTitle: ""
    property string jsonArtist: ""
    property string jsonArtUrl: ""
    property string jsonStatus: ""
    property bool rereadQueued: false

    property var lastActive: null

    property var lengthCache: ({})
    property real cachedLength: 0
    property real stableLength: 0
    property real lengthHint: 0

    function isIgnoredPlayer(player) {
        if (!player)
            return true;
        const md = player.metadata || ({});
        const text = [
            player.identity || "",
            player.dbusName || "",
            md["xesam:url"] || "",
            md["xesam:title"] || ""
        ].join(" ").toLowerCase();
        return text.includes("whatsapp") || (player.dbusName || "").endsWith("playerctld");
    }

    function matchesJsonTitle(player) {
        const md = player.metadata || ({});
        const wanted = String(jsonTitle || "").trim().toLowerCase();
        const actual = String(md["xesam:title"] || "").trim().toLowerCase();
        return wanted.length > 0 && actual.length > 0
            && (wanted === actual || wanted.includes(actual) || actual.includes(wanted));
    }

    // player.json often names the proxy player (playerctld), whose MPRIS object
    // has no usable position or length. Prefer the real playing player and only
    // fall back to the named proxy when nothing is actually playing.
    readonly property var mpris: {
        const list = Mpris.players.values.filter(p => !root.isIgnoredPlayer(p));
        const playing = list.filter(p => p.isPlaying);
        const named = playerName.length > 0 ? list.filter(p => (p.dbusName || "").includes(playerName)) : [];
        return playing.find(p => root.matchesJsonTitle(p))
            || playing[0]
            || named.find(p => p.isPlaying)
            || named[0]
            || (lastActive !== null && list.includes(lastActive) ? lastActive : null)
            || list[0]
            || null;
    }

    readonly property bool ready: jsonReady || mpris !== null
    readonly property bool hasPlayer: mpris !== null
    readonly property string status: jsonStatus.length > 0 ? jsonStatus : "Stopped"
    // The progress clock must follow the real player, not a stale player.json
    // status, otherwise it keeps advancing while the track is paused.
    readonly property bool isPlaying: root.mpris ? root.mpris.isPlaying : status === "Playing"
    readonly property bool hasMedia: status !== "Stopped"

    readonly property string title: jsonTitle
    readonly property string artist: jsonArtist
    readonly property string artUrl: jsonArtUrl

    function secondsFrom(raw, micros) {
        const n = Number(raw);
        if (!Number.isFinite(n) || n <= 0)
            return 0;
        return micros ? n / 1000000 : n;
    }

    // Firefox/Zen drops mpris:length while playing and only publishes it when
    // paused. Key the cache by the track URL so the total survives playback.
    function currentTrackKey() {
        const md = root.mpris && root.mpris.metadata ? root.mpris.metadata : ({});
        const url = String(md["xesam:url"] || "");
        if (url.length > 0)
            return "url:" + url;
        const id = String(md["mpris:trackid"] || "");
        const title = String(md["xesam:title"] || jsonTitle || "");
        const artist = String(md["xesam:artist"] || jsonArtist || "");
        if (id.length > 0 && id !== "/org/mpris/MediaPlayer2/firefox")
            return "id:" + id + "|" + title;
        return "title:" + title + "|" + artist;
    }

    readonly property string trackKey: root.currentTrackKey()

    readonly property real liveMprisLength: {
        if (!root.mpris)
            return 0;
        const md = root.mpris.metadata || ({});
        const fromMetadata = root.secondsFrom(md["mpris:length"], true);
        return fromMetadata > 0
            ? fromMetadata
            : (root.mpris.lengthSupported ? root.secondsFrom(root.mpris.length, false) : 0);
    }

    readonly property real length: root.liveMprisLength > 0
        ? root.liveMprisLength
        : (root.cachedLength > 0 ? root.cachedLength : (stableLength > 0 ? stableLength : lengthHint))

    property real position: 0
    property real basePosition: 0
    property double baseTime: Date.now()
    property string positionTrackKey: ""
    property real lastMprisPosition: -1
    property bool seekOverride: false
    readonly property real progressPercent: length > 0 ? Math.min(1, Math.max(0, position / length)) : 0

    onLiveMprisLengthChanged: {
        if (root.liveMprisLength > 0)
            root.noteLength(root.liveMprisLength);
    }

    onTrackKeyChanged: {
        const cached = Number(root.lengthCache[root.trackKey] ?? 0);
        root.cachedLength = cached > 0 ? cached : 0;
        root.resetPosition();
    }

    Component.onCompleted: {
        dbusListener.running = true;
        updateStatus();
    }

    onMprisChanged: {
        resetPosition();
        if (root.liveMprisLength > 0)
            root.noteLength(root.liveMprisLength);
    }

    onTitleChanged: lengthHint = 0

    Instantiator {
        model: Mpris.players

        delegate: QtObject {
            required property var modelData
            readonly property bool playing: modelData.isPlaying

            onPlayingChanged: if (playing && !root.isIgnoredPlayer(modelData))
                root.lastActive = modelData
            Component.onCompleted: if (playing && !root.isIgnoredPlayer(modelData))
                root.lastActive = modelData
        }
    }

    // playerctl-last-watcher owns player.json and signals after writing it.
    // Quickshell only re-reads that file here; it never collects metadata itself.
    function updateStatus() {
        if (readJson.running)
            rereadQueued = true;
        else
            readJson.running = true;
    }

    function updateMetadata(json) {
        const nextTitle = json.title ?? "";
        if (nextTitle !== jsonTitle)
            lengthHint = 0;

        playerName = json.player ?? "";
        jsonTitle = nextTitle;
        jsonArtist = json.artist ?? "";
        jsonArtUrl = json.artUrl ?? "";
        jsonStatus = json.status ?? "";

        const metadataLength = Number(json.length);
        if (Number.isFinite(metadataLength) && metadataLength > 0) {
            lengthHint = metadataLength;
            root.noteLength(metadataLength);
        }
    }

    function clampPos(p) {
        return Math.max(p, 0);
    }

    function noteLength(v) {
        const seconds = Number(v);
        if (!Number.isFinite(seconds) || seconds <= 0)
            return;

        if (seconds > stableLength)
            stableLength = seconds;

        const key = root.trackKey;
        if (key.length === 0)
            return;

        const previous = Number(root.lengthCache[key] ?? 0);
        if (seconds > previous) {
            const nextCache = Object.assign({}, root.lengthCache);
            nextCache[key] = seconds;
            root.lengthCache = nextCache;
        }
        root.cachedLength = Math.max(previous, seconds);
    }

    function resetPosition() {
        basePosition = 0;
        baseTime = Date.now();
        position = 0;
        stableLength = 0;
        lastMprisPosition = -1;
        root.syncMprisPosition();
    }

    function applyPosition(seconds, now) {
        basePosition = seconds;
        baseTime = now;
        position = clampPos(seconds);
    }

    // Quickshell already interpolates MPRIS position, but Firefox/Zen clears
    // Position to 0 and hides mpris:length while playing, then publishes the
    // real values on pause. Keep the last real anchor and reject that fake zero
    // so pause/resume cannot rewind the bar.
    function syncMprisPosition() {
        if (!root.hasPlayer)
            return;
        const seconds = Number(root.mpris.position);
        if (!Number.isFinite(seconds) || seconds < 0)
            return;
        const now = Date.now();
        const expected = basePosition + (root.isPlaying ? (now - baseTime) / 1000 : 0);

        if (root.trackKey !== positionTrackKey) {
            positionTrackKey = root.trackKey;
            lastMprisPosition = seconds;
            applyPosition(seconds, now);
            return;
        }

        if (seconds <= 0.25 && expected > 1 && !root.seekOverride)
            return;

        if (lastMprisPosition >= 0 && Math.abs(seconds - expected) < 0.25)
            return;

        lastMprisPosition = seconds;
        applyPosition(seconds, now);
    }

    onIsPlayingChanged: {
        basePosition = position;
        baseTime = Date.now();
        root.syncMprisPosition();
    }

    Timer {
        interval: Config.services.polling.playersPosition
        repeat: true
        running: root.hasPlayer
        triggeredOnStart: true
        onTriggered: {
            root.syncMprisPosition();
            if (root.isPlaying)
                root.position = root.clampPos(root.basePosition + (Date.now() - root.baseTime) / 1000);
        }
    }

    Connections {
        target: root.mpris
        ignoreUnknownSignals: true
        function onPositionChanged() {
            root.syncMprisPosition();
        }
    }

    Process {
        id: readJson
        command: ["playerctl-wrapper", "read-metadata"]

        stdout: StdioCollector {
            onStreamFinished: {
                const data = text.trim();
                if (data.length === 0) {
                    root.jsonReady = false;
                    return;
                }

                try {
                    root.updateMetadata(JSON.parse(data));
                    root.jsonReady = true;
                } catch (e) {
                    console.warn("[players] failed to parse metadata JSON", e);
                    root.jsonReady = false;
                }
            }
        }

        onExited: {
            if (root.rereadQueued) {
                root.rereadQueued = false;
                root.updateStatus();
            }
        }
    }

    Process {
        id: dbusListener
        command: ["stdbuf", "-oL", "dbus-monitor", "--session", "interface=org.quickshell.Services.Media", "interface=org.quickshell.Playerctl"]

        stdout: SplitParser {
            onRead: data => {
                if (!data.includes("Updated"))
                    return;
                root.updateStatus();
                if (data.includes("org.quickshell.Playerctl"))
                    root.userAction();
            }
        }
        onExited: dbusRetry.restart()
    }

    Timer {
        id: dbusRetry
        interval: Config.services.polling.playersDbusRetry
        repeat: false
        onTriggered: dbusListener.running = true
    }

    Process {
        id: controlProcess
    }

    function togglePlaying() {
        controlProcess.exec(["playerctl-wrapper", "playpause"]);
    }
    function next() {
        controlProcess.exec(["playerctl-wrapper", "next"]);
    }
    function previous() {
        controlProcess.exec(["playerctl-wrapper", "prev"]);
    }
    function seek(ms) {
        if (!root.mpris || !root.mpris.canSeek)
            return;
        const seconds = Math.max(0, Number(ms) / 1000);
        root.seekOverride = true;
        root.mpris.position = seconds;
        applyPosition(seconds, Date.now());
        lastMprisPosition = seconds;
        root.seekOverride = false;
    }
}
