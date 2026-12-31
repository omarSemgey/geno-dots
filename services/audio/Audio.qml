pragma Singleton

import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import Quickshell.Services.Mpris
import QtQuick
import "../.."

// Owns every audio decision: sink/source state, per-application stream data,
// glyph/label helpers and volume throttling. Views only render these values and
// forward user input.
Singleton {
    id: root

    readonly property var cfg: Config
    readonly property var mixer: cfg.audioMixer
    readonly property int volumeMax: Appearance.ui.osd.volumeMax
    readonly property int unityVolume: mixer.unityVolume ?? 100

    property bool ready: false
    property bool muted: false
    property real volume: 0
    readonly property int percentage: Math.round(volume * 100)

    property bool sourceReady: false
    property bool sourceMuted: false
    property real sourceVolume: 0
    readonly property int sourcePercentage: Math.round(sourceVolume * 100)

    // Pipewire sink enumeration lives here; the control-center menu only renders.
    readonly property var sinks: Pipewire.nodes.values.filter(n => n.isSink && !n.isStream && kindOf(n) !== "monitor")
    readonly property var current: Pipewire.defaultAudioSink
    readonly property bool hasExtra: sinks.some(n => ["bluetooth", "usb"].includes(kindOf(n)))

    // Per-application playback streams come from pactl on demand. appStreams is
    // the raw refresh; appRows is the stable model the mixer binds to so a
    // volume refresh never rebuilds a delegate in the middle of a drag.
    property var appStreams: []

    // dbusName -> pid, resolved lazily from the active MPRIS player.
    property var mprisPids: ({})

    readonly property alias appRows: streamRows
    readonly property int appCount: streamRows.count

    ListModel {
        id: streamRows
    }

    property int streamRevision: 0

    function appName(stream) {
        if (!stream)
            return "Unknown app";
        if (String(stream.name ?? "").length > 0)
            return String(stream.name);
        if (String(stream.binary ?? "").length > 0)
            return String(stream.binary);
        return "Unknown app";
    }

    // WhatsApp audio never belongs in the mixer. A browser-hosted WhatsApp
    // (e.g. Zen) can report the browser as its binary, so the label/media name
    // is checked as well; `hidden` carries matches from the rest of its block.
    function isHiddenStream(stream) {
        if (!stream)
            return true;
        if (stream.hidden)
            return true;
        return /whatsapp/i.test([stream.name, stream.binary, stream.title].join(" "));
    }

    function syncRows() {
        const incoming = (root.appStreams ?? []).filter(s => !root.isHiddenStream(s));
        const alive = {};
        for (let i = 0; i < incoming.length; i++)
            alive[String(incoming[i].id)] = true;

        for (let i = streamRows.count - 1; i >= 0; i--) {
            if (!alive[streamRows.get(i).sid])
                streamRows.remove(i);
        }

        for (let i = 0; i < incoming.length; i++) {
            const s = incoming[i];
            const sid = String(s.id);
            const row = {
                sid: sid,
                label: root.appName(s),
                title: String(s.title ?? ""),
                kind: (String(s.binary ?? "") + " " + String(s.name ?? "")).toLowerCase(),
                volume: Number(s.volume ?? 0),
                muted: Boolean(s.muted),
                pid: String(s.pid ?? ""),
                app: String(s.name ?? ""),
                binary: String(s.binary ?? ""),
                media: String(s.title ?? "")
            };
            let at = -1;
            for (let j = 0; j < streamRows.count; j++) {
                if (streamRows.get(j).sid === sid) {
                    at = j;
                    break;
                }
            }
            if (at < 0)
                streamRows.insert(Math.min(i, streamRows.count), row);
            else
                streamRows.set(at, row);
        }
    }

    onAppStreamsChanged: {
        root.syncRows();
        root.streamRevision++;
    }

    // A recognisable glyph per kind of app; anything unknown gets a speaker.
    function appGlyph(key) {
        const k = String(key ?? "");
        if (/spotify|rhythmbox|lollypop|amberol|deadbeef|strawberry|cmus|music/.test(k))
            return "󰎇";
        if (/zen|firefox|librewolf|floorp|chrom|brave|vivaldi|opera|edge|epiphany/.test(k))
            return "󰖟";
        if (/mpv|vlc|celluloid|totem|haruna|smplayer|jellyfin|kodi/.test(k))
            return "󱜏";
        if (/discord|vesktop/.test(k))
            return "󰙯";
        if (/signal|element|whatsapp/.test(k))
            return "󰍩";
        if (/telegram/.test(k))
            return "";
        if (/steam|lutris|heroic|retroarch|minecraft|game/.test(k))
            return "󰊗";
        if (/obs|record/.test(k))
            return "󰕧";
        return "󰜟";
    }

    function volumeGlyph(level, muted) {
        if (muted || level <= 0)
            return "󰖁";
        if (level < root.unityVolume / 3)
            return "󰕿";
        if (level < root.unityVolume * 2 / 3)
            return "󰖀";
        return "󰕾";
    }

    function clampVolume(percent) {
        const n = Number(percent);
        if (!Number.isFinite(n))
            return 0;
        return Math.max(0, Math.min(root.volumeMax, Math.round(n)));
    }

    function stepAppVolume(id, direction, current) {
        // Mirror the OSD/bar wheel behaviour: one step per gesture burst, then
        // ignore the rest of the touchpad's wheel events until the guard clears.
        if (wheelGuardTimer.running)
            return Number(current ?? 0);
        const step = Number(root.mixer.wheelStepPercent) || 1;
        let value = root.clampVolume(Number(current ?? 0) + (direction > 0 ? step : -step));
        if (Math.abs(value - root.unityVolume) <= root.mixer.snapTolerancePercent)
            value = root.unityVolume;
        root.commitAppVolume(id, value);
        wheelGuardTimer.start();
        return value;
    }

    function normText(v) {
        return String(v ?? "").toLowerCase().replace(/\.[a-z0-9]{2,4}$/, "").replace(/\s*[-–—]\s*(mpv|vlc|celluloid|totem|firefox|zen|chromium|chrome)$/i, "").replace(/[\s_\-–—:.,;!?()\[\]{}'"]+/g, "");
    }

    function playerTokens(player) {
        const out = [];
        const add = v => {
            const s = root.normText(v);
            if (s.length >= 3 && out.indexOf(s) < 0)
                out.push(s);
        };
        add(String(player?.dbusName ?? "").replace(/^org\.mpris\.MediaPlayer2\./, "").split(".")[0]);
        add(player?.desktopEntry);
        String(player?.identity ?? "").toLowerCase().split(/\s+/).forEach(add);
        return out;
    }

    // Mirrors NowPlayingSession.fromMusic without depending on that singleton,
    // which itself depends on ServiceAudio.
    function isInternalMusic(player) {
        const name = String(player?.dbusName ?? "");
        const url = String(player?.metadata?.["xesam:url"] ?? "");
        let path = "";
        if (url.startsWith("file://")) {
            try {
                path = decodeURIComponent(url.slice(7));
            } catch (e) {
                path = url.slice(7);
            }
        } else if (url.startsWith("/")) {
            path = url;
        }
        return ServiceMusic.hasTrack && ServiceMusic.engine && name.includes("mpv") && path.length > 0 && (path === (ServiceMusic.current ? ServiceMusic.current.path : "") || ServiceMusic.byPath[path] !== undefined);
    }

    function appMatches(row, tokens) {
        const hay = [row.app, row.binary, row.kind].map(root.normText).join(" ");
        for (const t of tokens) {
            if (t.length >= 3 && hay.includes(t))
                return true;
        }
        return false;
    }

    function titleMatches(row, titles) {
        for (const t of titles) {
            const want = root.normText(t);
            if (want.length < 3)
                continue;
            for (const have of [row.media, row.title, row.label]) {
                const h = root.normText(have);
                if (h.length >= 3 && (h.includes(want) || (want.includes(h) && h.length >= 6)))
                    return true;
            }
        }
        return false;
    }

    function mediaRows(player) {
        const dbus = String(player?.dbusName ?? "");
        const pid = String(root.mprisPids[dbus] ?? "");
        const tokens = root.playerTokens(player);
        const internal = root.isInternalMusic(player);
        const titles = [String(player?.trackTitle ?? "")];
        if (internal && ServiceMusic.current)
            titles.push(String(ServiceMusic.title ?? ""));

        const candidates = [];
        for (let i = 0; i < streamRows.count; i++) {
            const row = streamRows.get(i);
            const rowPid = String(row.pid ?? "");
            const byPid = !!pid && rowPid === pid;

            // Never steal a same-titled browser stream for internal mpv.
            if (internal && !byPid && !/mpv/.test(String(row.kind ?? "")))
                continue;

            const byApp = root.appMatches(row, tokens);
            const byTitle = root.titleMatches(row, titles);
            if (!byPid && !byApp && !byTitle)
                continue;

            candidates.push({
                sid: row.sid,
                volume: Number(row.volume ?? 0),
                byPid: byPid,
                byApp: byApp,
                byTitle: byTitle,
                index: i
            });
        }
        if (!candidates.length)
            return [];

        let pool = candidates.filter(c => c.byPid);
        if (!pool.length)
            pool = candidates.filter(c => c.byApp && c.byTitle);
        if (!pool.length)
            pool = candidates.filter(c => c.byApp);
        if (!pool.length && candidates.length === 1)
            pool = candidates;
        if (!pool.length || (pool.length > 1 && !pool.some(c => c.byPid)))
            return [];

        const scored = pool.map(c => ({
                    sid: c.sid,
                    volume: c.volume,
                    score: (c.byPid ? 8 : 0) + (c.byApp ? 4 : 0) + (c.byTitle ? 2 : 0) + c.index / 1000
                }));
        scored.sort((a, b) => b.score - a.score);
        return scored;
    }

    function lookupMprisPid() {
        const name = String(ServicePlayers.mpris?.dbusName ?? "");
        if (!name.startsWith("org.mpris.MediaPlayer2.") || root.mprisPids[name] !== undefined)
            return;
        mprisPidProc.busName = name;
        mprisPidProc.exec(["dbus-send", "--session", "--print-reply", "--reply-timeout=1000", "--dest=org.freedesktop.DBus", "/org/freedesktop/DBus", "org.freedesktop.DBus.GetConnectionUnixProcessID", "string:" + name]);
    }

    // Now Playing Up/Down: step the active player's mixer stream, never the
    // default sink and never another app's stream.
    function stepMediaVolume(direction) {
        const dir = direction > 0 ? 1 : -1;
        root.refreshApps();
        root.lookupMprisPid();
        const player = ServicePlayers.mpris;
        if (!player)
            return 0;
        const matches = root.mediaRows(player);
        if (!matches.length)
            return 0;
        return root.stepAppVolume(matches[0].sid, dir, matches[0].volume);
    }

    function mediaRowForPlayer(player) {
        const matches = root.mediaRows(player);
        return matches.length ? root.appRowById(matches[0].sid) : null;
    }

    function activeMediaRow() {
        root.refreshApps();
        root.lookupMprisPid();
        const player = ServicePlayers.mpris;
        return player ? root.mediaRowForPlayer(player) : null;
    }

    // live = a drag or wheel tick: coalesced like the mixer's slider. Without it
    // the value is committed to pactl right away.
    function setMediaVolume(percent, live) {
        root.refreshApps();
        root.lookupMprisPid();
        const player = ServicePlayers.mpris;
        if (!player)
            return 0;
        const matches = root.mediaRows(player);
        if (!matches.length)
            return 0;
        const row = root.appRowById(matches[0].sid);
        if (!row)
            return 0;
        const sid = String(row.sid ?? "");
        const value = root.clampVolume(percent);
        if (live)
            root.setAppVolumeLive(sid, value);
        else
            root.commitAppVolume(sid, value);
        for (let i = 0; i < streamRows.count; i++) {
            if (String(streamRows.get(i).sid) === sid) {
                streamRows.setProperty(i, "volume", value);
                break;
            }
        }
        return value;
    }

    function appRowById(id) {
        const sid = String(id ?? "");
        for (let i = 0; i < streamRows.count; i++) {
            const row = streamRows.get(i);
            if (String(row.sid) === sid)
                return row;
        }
        return null;
    }

    // Inverse of mediaRows(): score how confidently a mixer row belongs to a
    // specific MPRIS player. App identity outranks a shared title, so a browser
    // cannot steal an mpv row (or vice versa) just because both play the same
    // file.
    function appRowScore(player, row) {
        if (!player || !row)
            return 0;
        const dbus = String(player.dbusName ?? "");
        const pid = String(root.mprisPids[dbus] ?? "");
        const rowPid = String(row.pid ?? "");
        const byPid = !!pid && !!rowPid && pid === rowPid;
        const byApp = root.appMatches(row, root.playerTokens(player));
        const byTitle = root.titleMatches(row, [String(player.trackTitle ?? "")]);
        const internal = root.isInternalMusic(player);
        const mpvRow = /mpv/.test(String(row.kind ?? ""));

        if (internal && !byPid && !mpvRow)
            return 0;
        if (!internal && mpvRow && !byPid && !byApp)
            return 0;
        if (byPid)
            return 100;
        if (internal && mpvRow && byApp)
            return 80;
        if (byApp && byTitle)
            return 60;
        return byApp ? 40 : 0;
    }

    function playerForAppRow(id) {
        const row = root.appRowById(id);
        if (!row)
            return null;
        let best = null;
        let bestScore = 0;
        for (const player of Mpris.players.values) {
            const score = root.appRowScore(player, row);
            if (score > bestScore) {
                best = player;
                bestScore = score;
            }
        }
        return bestScore >= 40 ? best : null;
    }

    // Used by the mixer icon: toggle the player that owns this sink input,
    // not whatever player.json currently points at.
    function toggleAppPlayback(id) {
        const player = root.playerForAppRow(id);
        if (!player)
            return false;
        player.togglePlaying();
        return true;
    }

    function levelFraction(level) {
        return Math.max(0, Math.min(1, Number(level ?? 0) / root.volumeMax));
    }

    function isBoosted(level) {
        return Number(level ?? 0) > root.unityVolume;
    }

    function levelFromPosition(px, travel, knob) {
        const span = Math.max(1, Number(travel ?? 1));
        const f = Math.max(0, Math.min(1, (Number(px ?? 0) - Number(knob ?? 0) / 2) / span));
        let v = Math.round(f * root.volumeMax);
        if (Math.abs(v - root.unityVolume) <= root.mixer.snapTolerancePercent)
            v = root.unityVolume;
        return v;
    }

    // An event that arrives while a read is running marks it dirty, so it runs once more.
    property bool sinkDirty: false
    property bool sourceDirty: false
    property bool appsDirty: false

    function refreshSink() {
        if (getSink.running)
            root.sinkDirty = true;
        else
            getSink.running = true;
    }

    function refreshSource() {
        if (getSource.running)
            root.sourceDirty = true;
        else
            getSource.running = true;
    }

    function refreshApps() {
        if (getApps.running)
            root.appsDirty = true;
        else
            getApps.running = true;
    }

    function setAppVolumeNow(id, percent) {
        const value = root.clampVolume(percent);
        setAppProc.exec(["pactl", "set-sink-input-volume", String(id), value + "%"]);
        return value;
    }

    // Immediate API kept for non-view callers.
    function setAppVolume(id, percent) {
        return root.setAppVolumeNow(id, percent);
    }

    // Drag updates are coalesced: the first move applies immediately, later
    // moves are batched into one command per send interval. The final release
    // always commits the exact last value.
    property var pendingVolumes: ({})

    function setAppVolumeLive(id, percent) {
        const key = String(id);
        const value = root.clampVolume(percent);
        if (!volumeSendTimer.running) {
            root.setAppVolumeNow(key, value);
            volumeSendTimer.start();
            return value;
        }
        root.pendingVolumes[key] = value;
        return value;
    }

    function flushAppVolumes() {
        const pending = root.pendingVolumes;
        root.pendingVolumes = ({});
        if (volumeSendTimer.running)
            volumeSendTimer.stop();
        const keys = Object.keys(pending);
        for (let i = 0; i < keys.length; i++)
            root.setAppVolumeNow(keys[i], pending[keys[i]]);
    }

    function commitAppVolume(id, percent) {
        root.pendingVolumes[String(id)] = root.clampVolume(percent);
        root.flushAppVolumes();
    }

    Timer {
        id: volumeSendTimer
        interval: root.mixer.volumeSendIntervalMs
        repeat: false
        onTriggered: root.flushAppVolumes()
    }

    Timer {
        id: wheelGuardTimer
        interval: root.mixer.volumeSendIntervalMs
        repeat: false
    }

    function toggleAppMute(id) {
        setAppProc.exec(["pactl", "set-sink-input-mute", String(id), "toggle"]);
    }

    function kindOf(node) {
        if (!node)
            return "speaker";
        const id = (node.name + " " + node.description).toLowerCase();
        if (id.includes("bluez"))
            return "bluetooth";
        if (id.includes("hdmi") || id.includes("displayport"))
            return "monitor";
        if (id.includes("usb"))
            return "usb";
        return "speaker";
    }

    function isCurrent(node) {
        return current && node && current.id === node.id;
    }

    function setDefaultSink(node) {
        if (node)
            Pipewire.preferredDefaultAudioSink = node;
    }

    PwObjectTracker {
        objects: root.sinks
    }

    Component.onCompleted: {
        audioMonitor.running = true;
        getSink.running = true;
        getSource.running = true;
        root.refreshApps();
    }

    readonly property int volumeStep: Math.max(1, Math.min(100, root.cfg.osd.volumeStep))

    function increaseVolume() {
        if (setVolProc.running)
            return;
        setVolProc.command = ["pamixer", "--allow-boost", "-i", String(root.volumeStep)];
        setVolProc.running = true;
    }

    function decreaseVolume() {
        if (setVolProc.running)
            return;
        setVolProc.command = ["pamixer", "--allow-boost", "-d", String(root.volumeStep)];
        setVolProc.running = true;
    }

    // Latest value requested while pamixer was still running, -1 when none.
    property int queuedVolume: -1

    function setVolume(percent) {
        if (setVolProc.running) {
            root.queuedVolume = root.clampVolume(percent);
            return;
        }
        setVolProc.command = ["pamixer", "--allow-boost", "--set-volume", root.clampVolume(percent).toString()];
        setVolProc.running = true;
    }

    function stepDefaultSinkVolume(direction) {
        const step = Number(root.mixer.wheelStepPercent) || 1;
        const base = root.queuedVolume >= 0 ? root.queuedVolume : root.percentage;
        let value = root.clampVolume(base + (direction > 0 ? step : -step));
        if (Math.abs(value - root.unityVolume) <= root.mixer.snapTolerancePercent)
            value = root.unityVolume;
        root.setVolume(value);
        return value;
    }

    function toggleMute() {
        if (setMuteProc.running)
            return;
        setMuteProc.command = ["sh", "-c", "pamixer -t"];
        setMuteProc.running = true;
    }

    function setMuted(muted) {
        if (setMuteProc.running)
            return;
        setMuteProc.command = ["sh", "-c", muted ? "pamixer -m" : "pamixer -u"];
        setMuteProc.running = true;
    }

    function toggleSourceMute() {
        if (setSourceMuteProc.running)
            return;
        setSourceMuteProc.command = ["sh", "-c", "pamixer --default-source -t"];
        setSourceMuteProc.running = true;
    }

    function setSourceMuted(muted) {
        if (setSourceMuteProc.running)
            return;
        setSourceMuteProc.command = ["sh", "-c", muted ? "pamixer --default-source -m" : "pamixer --default-source -u"];
        setSourceMuteProc.running = true;
    }

    Process {
        id: audioMonitor
        command: ["pactl", "subscribe"]
        stdout: SplitParser {
            onRead: data => {
                const line = String(data).toLowerCase();
                if (line.includes("sink-input")) {
                    root.refreshApps();
                } else if (line.includes("sink")) {
                    root.refreshSink();
                }
                if (line.includes("source"))
                    root.refreshSource();
            }
        }
        onExited: monitorRetry.restart()
    }

    Timer {
        id: monitorRetry
        interval: cfg.services.polling.audio
        repeat: false
        onTriggered: audioMonitor.running = true
    }

    Timer {
        interval: cfg.services.polling.audio
        running: !audioMonitor.running
        repeat: true
        onTriggered: {
            if (!getSink.running)
                getSink.running = true;
            if (!getSource.running)
                getSource.running = true;
            root.refreshApps();
        }
    }

    Process {
        id: getSink
        command: ["wpctl", "get-volume", "@DEFAULT_AUDIO_SINK@"]
        onExited: {
            if (!root.sinkDirty)
                return;
            root.sinkDirty = false;
            Qt.callLater(root.refreshSink);
        }

        stdout: StdioCollector {
            onStreamFinished: {
                const s = text.trim();

                const m = s.match(/Volume:\s*([0-9.]+)/);
                if (m) {
                    const v = parseFloat(m[1]);
                    if (!isNaN(v)) {
                        root.ready = true;
                        root.volume = Math.max(0, Math.min(1.5, v));
                    }
                }
                root.muted = /\[MUTED\]/.test(s);
            }
        }
    }

    Process {
        id: getSource
        command: ["wpctl", "get-volume", "@DEFAULT_AUDIO_SOURCE@"]
        onExited: {
            if (!root.sourceDirty)
                return;
            root.sourceDirty = false;
            Qt.callLater(root.refreshSource);
        }

        stdout: StdioCollector {
            onStreamFinished: {
                const s = text.trim();
                const m = s.match(/Volume:\s*([0-9.]+)/);
                if (m) {
                    const v = parseFloat(m[1]);
                    if (!isNaN(v)) {
                        root.sourceReady = true;
                        root.sourceVolume = Math.max(0, Math.min(1.5, v));
                    }
                }
                root.sourceMuted = /\[MUTED\]/.test(s);
            }
        }
    }

    Process {
        id: getApps

        command: ["pactl", "list", "sink-inputs"]

        onExited: {
            if (!root.appsDirty)
                return;
            root.appsDirty = false;
            Qt.callLater(root.refreshApps);
        }

        stdout: StdioCollector {
            onStreamFinished: {
                const streams = [];
                let current = null;
                for (const line of text.split("\n")) {
                    const header = line.match(/^Sink Input #(\d+)/);
                    if (header) {
                        current = {
                            id: header[1],
                            pid: "",
                            name: "",
                            title: "",
                            binary: "",
                            volume: 0,
                            muted: false,
                            hidden: false
                        };
                        streams.push(current);
                        continue;
                    }
                    if (!current)
                        continue;
                    // Check every property line, not just the parsed fields:
                    // Zen-hosted WhatsApp may only identify itself via an
                    // icon/property while the binary still reads "zen".
                    if (/whatsapp/i.test(line))
                        current.hidden = true;
                    const pid = line.match(/^\s*application\.process\.id = "(\d+)"/);
                    if (pid) {
                        current.pid = pid[1];
                        continue;
                    }
                    const mute = line.match(/^\s*Mute:\s*(yes|no)/);
                    if (mute) {
                        current.muted = mute[1] === "yes";
                        continue;
                    }
                    const vol = line.match(/^\s*Volume:.*?(\d+)%/);
                    if (vol) {
                        current.volume = parseInt(vol[1], 10);
                        continue;
                    }
                    const app = line.match(/^\s*application\.name = "([^"]*)"/);
                    if (app) {
                        current.name = app[1];
                        continue;
                    }
                    const bin = line.match(/^\s*application\.process\.binary = "([^"]*)"/);
                    if (bin) {
                        current.binary = bin[1];
                        continue;
                    }
                    const media = line.match(/^\s*media\.name = "([^"]*)"/);
                    if (media) {
                        current.title = media[1];
                        continue;
                    }
                }
                root.appStreams = streams.filter(s => !root.isHiddenStream(s));
            }
        }
    }

    Process {
        id: mprisPidProc

        property string busName: ""

        stdout: StdioCollector {
            onStreamFinished: {
                const m = text.match(/uint32\s+(\d+)/);
                if (m && mprisPidProc.busName) {
                    root.mprisPids[mprisPidProc.busName] = m[1];
                    // Views that key off `streamRevision` (Now Playing's volume
                    // row) must re-resolve their stream now that the pid is known.
                    root.streamRevision++;
                }
            }
        }
    }

    Process {
        id: setAppProc

        onExited: root.refreshApps()
    }

    Process {
        id: setVolProc

        onExited: {
            const queued = root.queuedVolume;
            root.queuedVolume = -1;
            if (queued >= 0)
                Qt.callLater(root.setVolume, queued);
            else
                root.refreshSink();
        }
    }

    Process {
        id: setMuteProc

        onExited: {
            root.refreshSink();
        }
    }

    Process {
        id: setSourceVolProc

        onExited: {
            root.refreshSource();
        }
    }

    Process {
        id: setSourceMuteProc

        onExited: {
            root.refreshSource();
        }
    }
}
