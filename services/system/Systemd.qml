pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

import "../.."

// Reads systemd state on demand. No synthetic data: units come from
// `systemctl list-units`, recency from the journal and `systemctl show`, and logs
// from `journalctl -o json`. Parsing is done in small bounded chunks here
// (WorkerScript deserialization segfaulted on large payloads in Qt 6.12).
Singleton {
    id: root

    readonly property var cfg: Config
    readonly property var scfg: cfg.systemd

    readonly property bool visible: ServiceShellState.isOpen("systemd")

    property string scope: "system"         // "system" | "user"
    property string query: ""
    property int selected: 0
    property string stateFilter: "all"      // service list: "all" | "active" | "failed"
    property string logFilter: "all"        // log lines: "all" | "error" | "warning" | "success"
    property string timeMode: scfg.defaultTimeMode  // "relative" | "clock"
    property bool copied: false

    property bool loadingUnits: false
    property bool loadingLogs: false
    property string errorText: ""
    property string logsError: ""

    property var rawUnits: []
    property var journalActivity: ({})      // unit -> ms of its newest journal line
    property var stateActivity: ({})        // unit -> ms of its last state change
    property var units: []                  // rawUnits, newest activity first
    property var logEntries: []             // oldest -> newest, repeats already collapsed
    property var logCounts: ({ all: 0, error: 0, warning: 0, success: 0, info: 0 })

    // Ticks while the panel is open so "5 min ago" keeps up with the clock.
    property double now: Date.now()

    readonly property var logFilters: ["all", "error", "warning", "success"]
    readonly property var stateFilters: ["all", "active", "failed"]

    // ---- derived lists -------------------------------------------------------------

    readonly property var filtered: {
        const q = String(root.query ?? "").trim().toLowerCase();
        const sf = root.stateFilter;
        return (root.units ?? []).filter(u => {
            if (sf === "active" && u.active !== "active")
                return false;
            if (sf === "failed" && u.active !== "failed")
                return false;
            if (q.length === 0)
                return true;
            return [u.unit, u.description, u.active, u.sub].join(" ").toLowerCase().indexOf(q) >= 0;
        });
    }

    readonly property var stateCounts: {
        const q = String(root.query ?? "").trim().toLowerCase();
        let active = 0;
        let failed = 0;
        let total = 0;
        for (const u of (root.units ?? [])) {
            if (q.length > 0) {
                const hay = [u.unit, u.description, u.active, u.sub].join(" ").toLowerCase();
                if (hay.indexOf(q) < 0)
                    continue;
            }
            total++;
            if (u.active === "active")
                active++;
            else if (u.active === "failed")
                failed++;
        }
        return { all: total, active: active, failed: failed };
    }

    readonly property int count: filtered.length
    readonly property var current: count > 0 ? filtered[Math.max(0, Math.min(root.selected, count - 1))] : null
    readonly property string currentUnit: current ? String(current.unit ?? "") : ""

    // What the log view shows: the chosen level, plus day separators in clock mode so
    // each line only needs its time of day.
    readonly property var visibleLogs: {
        const f = root.logFilter;
        const clock = root.timeMode === "clock";
        const out = [];
        let day = -1;
        for (const e of (root.logEntries ?? [])) {
            if (f !== "all" && e.level !== f)
                continue;
            if (clock) {
                const d = new Date(e.t);
                const key = d.getFullYear() * 10000 + d.getMonth() * 100 + d.getDate();
                if (key !== day) {
                    day = key;
                    out.push({ kind: "day", t: e.t });
                }
            }
            out.push(e);
        }
        return out;
    }

    // ---- time text -----------------------------------------------------------------
    // Pure functions of their arguments, so a binding that passes `now` and the mode in
    // re-evaluates when either changes.

    function relativeTime(ms, now) {
        const s = Math.max(0, Math.round((now - ms) / 1000));
        if (s < 5)
            return "just now";
        if (s < 60)
            return s + "s ago";
        const m = Math.floor(s / 60);
        if (m < 60)
            return m + " min ago";
        const h = Math.floor(m / 60);
        if (h < 24)
            return h + " h ago";
        const d = Math.floor(h / 24);
        if (d < 7)
            return d + (d === 1 ? " day ago" : " days ago");
        return Qt.formatDateTime(new Date(ms), "d MMM");
    }

    // Compact version for the service list: "now", "5m", "3h", "2d".
    function shortAgo(ms, now) {
        if (!(ms > 0))
            return "";
        const s = Math.max(0, Math.round((now - ms) / 1000));
        if (s < 60)
            return "now";
        const m = Math.floor(s / 60);
        if (m < 60)
            return m + "m";
        const h = Math.floor(m / 60);
        if (h < 24)
            return h + "h";
        const d = Math.floor(h / 24);
        if (d < 14)
            return d + "d";
        return Qt.formatDateTime(new Date(ms), "d MMM");
    }

    function clockTime(ms) {
        return Qt.formatDateTime(new Date(ms), root.scfg.clockFormat);
    }

    function timeLabel(ms, mode, now) {
        return mode === "clock" ? root.clockTime(ms) : root.relativeTime(ms, now);
    }

    function dayLabel(ms, now) {
        const d = new Date(ms);
        const n = new Date(now);
        const start = x => new Date(x.getFullYear(), x.getMonth(), x.getDate()).getTime();
        const diff = Math.round((start(n) - start(d)) / 86400000);
        if (diff === 0)
            return "Today";
        if (diff === 1)
            return "Yesterday";
        return Qt.formatDateTime(d, d.getFullYear() === n.getFullYear() ? "dddd, d MMMM" : "d MMMM yyyy");
    }

    // ---- panel control -------------------------------------------------------------

    function show() {
        ServiceShellState.show("systemd");
    }
    function hide() {
        ServiceShellState.close("systemd");
    }
    function toggle() {
        ServiceShellState.toggle("systemd");
    }

    Component.onCompleted: {
        // Load once at startup, alongside the other long-lived services, so the
        // first open doesn't stall on systemctl/journalctl.
        root.now = Date.now();
        root.refreshUnits();
    }

    onVisibleChanged: {
        if (root.visible) {
            root.query = "";
            root.stateFilter = "all";
            root.logFilter = "all";
            root.selected = 0;
            root.now = Date.now();
            // Data is already loaded at startup: just fetch the selected service's logs.
            if (root.units.length === 0 && !root.loadingUnits)
                root.refreshUnits();
            else
                root.refreshLogs();
        } else {
            root.query = "";
            root.logEntries = [];
            root.logCounts = { all: 0, error: 0, warning: 0, success: 0, info: 0 };
            root.logsError = "";
            logsDebounce.stop();
        }
    }

    function setQuery(text) {
        root.query = String(text ?? "");
        root.selected = 0;
    }

    function move(delta) {
        const n = root.count;
        if (n <= 0) {
            root.selected = 0;
            return;
        }
        root.selected = Math.max(0, Math.min(root.selected + delta, n - 1));
    }

    function select(index) {
        const n = root.count;
        if (n <= 0) {
            root.selected = 0;
            return;
        }
        root.selected = Math.max(0, Math.min(index, n - 1));
    }

    // Keep the same service selected after the list re-sorts or a filter changes.
    function _keepSelection(unit) {
        if (!unit) {
            root.selected = 0;
            return;
        }
        const found = root.filtered.findIndex(u => u.unit === unit);
        root.selected = found >= 0 ? found : 0;
    }

    function setScope(next) {
        const s = next === "user" ? "user" : "system";
        if (root.scope === s)
            return;
        root.scope = s;
        root.selected = 0;
        root.rawUnits = [];
        root.units = [];
        root.journalActivity = ({});
        root.stateActivity = ({});
        root.refreshUnits();
    }

    function setStateFilter(f) {
        const keep = root.currentUnit;
        root.stateFilter = root.stateFilters.indexOf(f) >= 0 ? f : "all";
        root._keepSelection(keep);
    }
    function cycleStateFilter() {
        const i = root.stateFilters.indexOf(root.stateFilter);
        root.setStateFilter(root.stateFilters[(i + 1) % root.stateFilters.length]);
    }

    function setLogFilter(f) {
        root.logFilter = root.logFilters.indexOf(f) >= 0 ? f : "all";
    }
    function cycleLogFilter() {
        const i = root.logFilters.indexOf(root.logFilter);
        root.logFilter = root.logFilters[(i + 1) % root.logFilters.length];
    }

    function setTimeMode(m) {
        root.timeMode = m === "clock" ? "clock" : "relative";
    }
    function toggleTimeMode() {
        root.timeMode = root.timeMode === "clock" ? "relative" : "clock";
    }

    // ---- copying -------------------------------------------------------------------

    function _flashCopied() {
        root.copied = true;
        copiedTimer.restart();
    }

    function copyLine(text) {
        copyProc.exec(["wl-copy", String(text ?? "")]);
        root._flashCopied();
    }

    function copyVisible() {
        const lines = [];
        for (const e of root.visibleLogs) {
            if (e.kind !== "line")
                continue;
            lines.push(Qt.formatDateTime(new Date(e.t), "yyyy-MM-dd HH:mm:ss") + "  " + e.msg + (e.n > 1 ? "  (x" + e.n + ")" : ""));
        }
        if (lines.length === 0)
            return;
        copyProc.exec(["wl-copy", lines.join("\n")]);
        root._flashCopied();
    }

    // ---- loading the service list --------------------------------------------------

    property int _refreshSeq: 0
    property int _activitySeq: 0
    property int _statesSeq: 0
    property bool _refreshQueued: false
    property bool _unitsDone: true
    property bool _activityDone: true
    property bool _statesDone: true
    property var _activityMap: ({})
    property var _stateParse: ({ map: ({}), id: "", stamp: "" })

    function _sysctl(args) {
        return root.scope === "user" ? ["systemctl", "--user"].concat(args) : ["systemctl"].concat(args);
    }
    function _journalctl(args) {
        return root.scope === "user" ? ["journalctl", "--user"].concat(args) : ["journalctl"].concat(args);
    }


    function _limitedLines(value, fallback, max) {
        const n = Number(value);
        const base = Number.isFinite(n) && n > 0 ? Math.floor(n) : fallback;
        return Math.max(50, Math.min(base, max));
    }

    function refreshUnits() {
        // One refresh at a time: a request that arrives mid-flight re-runs afterwards.
        if (root.loadingUnits) {
            root._refreshQueued = true;
            return;
        }
        root._refreshSeq++;
        root.loadingUnits = true;
        root.errorText = "";
        root._unitsDone = false;
        root._activityDone = false;
        root._statesDone = false;
        root._refreshQueued = false;
        root._logsStale = true;

        const activityLines = root._limitedLines(root.scfg.activityLines, 4000, 4000);
        const activitySince = String(root.scfg.activitySince ?? "-7d");

        root._activitySeq = root._refreshSeq;
        root._statesSeq = root._refreshSeq;
        root._activityMap = ({});
        root._stateParse = { map: ({}), id: "", stamp: "" };

        unitsProc.command = root._sysctl(["list-units", "--type=service", "--all", "--no-pager", "--no-legend", "--plain", "--output=json"]);
        unitsProc.running = true;

        // Bound the payload; parsed line-by-line (no WorkerScript, which segfaulted).
        activityProc.command = root._journalctl(["--no-pager", "-o", "json", "--output-fields=_SYSTEMD_UNIT,UNIT,_SYSTEMD_USER_UNIT,USER_UNIT,__REALTIME_TIMESTAMP", "--since", activitySince, "-n", String(activityLines)]);
        activityProc.running = true;

        statesProc.command = ["env", "LC_ALL=C"].concat(root._sysctl(["show", "*.service", "--timestamp=utc", "--property=Id,StateChangeTimestamp", "--no-pager"]));
        statesProc.running = true;
    }

    function _checkLoaded() {
        if (!(root._unitsDone && root._activityDone && root._statesDone))
            return;
        if (root._refreshQueued) {
            // The scope or a refresh request changed while this ran: don't show stale data.
            root.loadingUnits = false;
            queuedRefresh.restart();
            return;
        }
        root._rebuild();
        root.loadingUnits = false;
    }

    function _rebuild() {
        const keep = root.currentUnit;
        const j = root.journalActivity ?? {};
        const s = root.stateActivity ?? {};
        const list = root.rawUnits.map(u => ({
                    unit: u.unit,
                    description: u.description,
                    load: u.load,
                    active: u.active,
                    sub: u.sub,
                    last: Math.max(j[u.unit] || 0, s[u.unit] || 0)
                }));
        // Whatever did something most recently first; never-seen services fall back to A-Z.
        list.sort((a, b) => (b.last - a.last) || (a.unit < b.unit ? -1 : a.unit > b.unit ? 1 : 0));
        root.units = list;
        root._keepSelection(keep);

        // The selected service didn't change (so nothing refetched the logs): do it now.
        if (root._logsStale) {
            root._logsStale = false;
            root.refreshLogs();
        }
    }

    // ---- loading logs --------------------------------------------------------------

    property int _logsSeq: 0
    property int _logsRunSeq: 0
    property string _logsRunUnit: ""
    property bool _logsQueued: false
    property bool _logsStale: false
    property var _logParse: ({ entries: [], counts: { all: 0, error: 0, warning: 0, success: 0, info: 0 } })

    // Debounced, so holding an arrow key through the list doesn't spawn a journalctl per row.
    function refreshLogs() {
        root._logsStale = false;
        if (!root.currentUnit) {
            root.logEntries = [];
            root.loadingLogs = false;
            return;
        }
        root.loadingLogs = true;
        logsDebounce.restart();
    }

    function _runLogs() {
        const unit = root.currentUnit;
        if (!unit || !root.visible) {
            root.loadingLogs = false;
            return;
        }
        if (logsProc.running) {
            root._logsQueued = true;
            return;
        }
        root._logsQueued = false;
        root._logsSeq++;
        root._logsRunSeq = root._logsSeq;
        root._logsRunUnit = unit;
        root._logParse = { entries: [], counts: { all: 0, error: 0, warning: 0, success: 0, info: 0 } };
        root.logsError = "";
        const logLines = root._limitedLines(root.scfg.logLines, 400, 400);
        logsProc.command = root._journalctl(["-u", unit, "-n", String(logLines), "--no-pager", "-o", "json", "--output-fields=MESSAGE,PRIORITY,__REALTIME_TIMESTAMP"]);
        logsProc.running = true;
    }

    onCurrentUnitChanged: {
        if (!root.visible)
            return;
        root.logEntries = [];
        root.logCounts = { all: 0, error: 0, warning: 0, success: 0, info: 0 };
        root.refreshLogs();
    }

    // ---- plumbing ------------------------------------------------------------------

    Timer {
        id: tick
        interval: 5000
        running: root.visible
        repeat: true
        onTriggered: root.now = Date.now()
    }

    Timer {
        id: logsDebounce
        interval: 120
        onTriggered: root._runLogs()
    }

    Timer {
        id: queuedRefresh
        interval: 60
        onTriggered: root.refreshUnits()
    }

    Timer {
        id: copiedTimer
        interval: 1400
        onTriggered: root.copied = false
    }

    // WorkerScript was removed: Qt 6.12 WorkerScript deserialization segfaulted on
    // large journal payloads. Parsing runs here on bounded line chunks instead.

    function _decodeMessage(m) {
        if (m === null || m === undefined)
            return "(message too long to show)";
        let s;
        if (typeof m === "string") {
            s = m;
        } else if (Array.isArray(m)) {
            // journalctl may emit non-UTF8 as byte arrays.
            let raw = "";
            for (let i = 0; i < m.length; i++)
                raw += String.fromCharCode(m[i]);
            try {
                s = decodeURIComponent(escape(raw));
            } catch (e) {
                s = raw;
            }
        } else {
            s = String(m);
        }
        return s.replace(/\u001b\[[0-9;?]*[ -\/]*[@-~]/g, "").replace(/\t/g, "    ").replace(/\s+$/, "");
    }

    function _classify(msg, priority) {
        const status = msg.match(/\bstatus=(\d+)\//);
        if (status && status[1] !== "0")
            return "error";
        if (priority <= 3)
            return "error";
        if (/\b(error|errors|fail|failed|failing|failure|fatal|panic|segfault|segmentation fault|core dumped|coredump|exception|traceback|crashed|crash|denied|refused|timed out|unreachable|killed|aborted|corrupt|corrupted|repeated too quickly)\b/i.test(msg)
            && !/\b(no|0|zero|without)\s+(errors?|failures?)\b/i.test(msg))
            return "error";
        if (priority === 4 || /\b(warn|warning|warnings|deprecated|retry|retrying|degraded|could not|couldn't|cannot|can't|unable to|not found|missing|ignored|ignoring|stale|scheduled restart job|stop job is running)\b/i.test(msg))
            return "warning";
        if (/^(started|finished|reached target|listening on|mounted|activated|reloaded|succeeded)\b/i.test(msg))
            return "success";
        if (/(deactivated successfully|succeeded|completed successfully|successfully|\bsuccess\b|\bsuccessful\b|status=0\/SUCCESS|\bconnected\b|\bready\b)/i.test(msg)
            && !/\b(not|never|no longer|isn't|wasn't|aren't|failed to|unable to)\b/i.test(msg))
            return "success";
        return "info";
    }

    function _parseLogChunk(text, state) {
        const lines = String(text ?? "").split("\n");
        for (let i = 0; i < lines.length; i++) {
            const line = lines[i];
            if (line.length < 2)
                continue;
            let o;
            try {
                o = JSON.parse(line);
            } catch (e) {
                continue;
            }
            const msg = root._decodeMessage(o.MESSAGE);
            if (msg.length === 0)
                continue;
            let priority = parseInt(o.PRIORITY, 10);
            if (isNaN(priority))
                priority = 6;
            const level = root._classify(msg, priority);
            const t = Number(o.__REALTIME_TIMESTAMP) / 1000;
            state.counts.all++;
            state.counts[level]++;
            const last = state.entries.length > 0 ? state.entries[state.entries.length - 1] : null;
            if (last && last.level === level && last.msg === msg) {
                last.n++;
                last.tEnd = t;
                continue;
            }
            state.entries.push({ kind: "line", t: t, tEnd: t, level: level, msg: msg, n: 1 });
        }
    }

    function _parseActivityChunk(text, map) {
        const lines = String(text ?? "").split("\n");
        const keys = ["_SYSTEMD_UNIT", "UNIT", "_SYSTEMD_USER_UNIT", "USER_UNIT"];
        for (let i = 0; i < lines.length; i++) {
            const line = lines[i];
            if (line.length < 2)
                continue;
            let o;
            try {
                o = JSON.parse(line);
            } catch (e) {
                continue;
            }
            const t = Number(o.__REALTIME_TIMESTAMP) / 1000;
            if (!isFinite(t))
                continue;
            for (let k = 0; k < keys.length; k++) {
                const v = o[keys[k]];
                const pushName = (name) => {
                    if (typeof name !== "string")
                        return;
                    if (name.indexOf(".service") !== name.length - 8)
                        return;
                    if (!(map[name] >= t))
                        map[name] = t;
                };
                if (typeof v === "string")
                    pushName(v);
                else if (Array.isArray(v))
                    for (let n = 0; n < v.length; n++)
                        pushName(v[n]);
            }
        }
    }

    function _parseStatesLine(line, state) {
        // systemctl show output arrives as key=value blocks separated by blank lines.
        const l = String(line ?? "");
        if (l.length === 0) {
            const m = /(\d{4})-(\d{2})-(\d{2}) (\d{2}):(\d{2}):(\d{2})/.exec(state.stamp);
            if (state.id && m)
                state.map[state.id] = Date.UTC(Number(m[1]), Number(m[2]) - 1, Number(m[3]), Number(m[4]), Number(m[5]), Number(m[6]));
            state.id = "";
            state.stamp = "";
            return;
        }
        if (l.indexOf("Id=") === 0)
            state.id = l.slice(3).trim();
        else if (l.indexOf("StateChangeTimestamp=") === 0)
            state.stamp = l.slice(21);
    }

    Process {
        id: unitsProc
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const parsed = JSON.parse(text || "[]");
                    const list = Array.isArray(parsed) ? parsed : [];
                    root.rawUnits = list.map(u => ({
                                unit: String(u.unit ?? ""),
                                description: String(u.description ?? ""),
                                load: String(u.load ?? ""),
                                active: String(u.active ?? ""),
                                sub: String(u.sub ?? "")
                            })).filter(u => u.unit.length > 0);
                    root.errorText = "";
                } catch (e) {
                    root.rawUnits = [];
                    root.errorText = "Failed to read systemd units";
                    console.warn("Systemd units parse failed:", e);
                }
                root._unitsDone = true;
                root._checkLoaded();
            }
        }
        stderr: StdioCollector {
            onStreamFinished: {
                if (String(text || "").trim().length > 0 && root.rawUnits.length === 0)
                    root.errorText = String(text).trim();
            }
        }
    }

    Process {
        id: activityProc
        stdout: SplitParser {
            splitMarker: "\n"
            onRead: line => {
                if (root._activitySeq !== root._refreshSeq)
                    return;
                root._parseActivityChunk(line, root._activityMap);
            }
        }
        onExited: {
            if (root._activitySeq !== root._refreshSeq)
                return;
            root.journalActivity = root._activityMap;
            root._activityMap = ({});
            root._activityDone = true;
            root._checkLoaded();
        }
    }

    Process {
        id: statesProc
        stdout: SplitParser {
            splitMarker: "\n"
            onRead: line => {
                if (root._statesSeq !== root._refreshSeq)
                    return;
                root._parseStatesLine(line, root._stateParse);
            }
        }
        onExited: {
            if (root._statesSeq !== root._refreshSeq)
                return;
            // flush last block
            root._parseStatesLine("", root._stateParse);
            root.stateActivity = root._stateParse.map;
            root._stateParse = { map: ({}), id: "", stamp: "" };
            root._statesDone = true;
            root._checkLoaded();
        }
    }

    Process {
        id: logsProc

        stdout: SplitParser {
            splitMarker: "\n"
            onRead: line => {
                if (root._logsSeq !== root._logsRunSeq || root._logsRunUnit !== root.currentUnit)
                    return;
                root._parseLogChunk(line, root._logParse);
            }
        }
        stderr: StdioCollector {
            onStreamFinished: root.logsError = String(text ?? "").trim()
        }
        onExited: {
            if (root._logsSeq === root._logsRunSeq && root._logsRunUnit === root.currentUnit) {
                root.logEntries = root._logParse.entries;
                root.logCounts = root._logParse.counts;
                root.loadingLogs = false;
            }
            // A different service was picked while this ran: fetch that one next.
            if (root._logsQueued)
                Qt.callLater(root._runLogs);
        }
    }

    Process {
        id: copyProc
    }

    IpcHandler {
        target: "systemd"

        function toggle(): void { root.toggle(); }
        function show(): void { root.show(); }
        function hide(): void { root.hide(); }
        function refresh(): void { root.refreshUnits(); }
    }
}
