import QtQuick
import Quickshell
import Quickshell.Io

import "../.."

// Application search mode: owns the desktop-entry snapshot, its history and
// the ranking that produces the visible list. The service only forwards input.
ServiceOmniboxMode {
    id: root

    modeId: "apps"
    icon: "󰍉"
    placeholder: "Search applications..."
    compact: false

    readonly property var cfg: Config

    property var allEntries: []
    property var entries: []
    property var byId: ({})
    property var history: ({})

    function ensureLoaded() {
        if (root.allEntries.length === 0)
            root.reload();
    }

    function refresh() {
        if (root.active)
            root.rank();
    }

    // Desktop entries arrive asynchronously, so take a plain snapshot instead
    // of letting the view touch the live applications model.
    function reload() {
        const apps = DesktopEntries.applications.values ?? [];
        const byId = {};
        const plain = [];

        for (const entry of apps) {
            if (!entry || !entry.id)
                continue;
            const item = {
                id: String(entry.id ?? ""),
                name: String(entry.name ?? ""),
                genericName: String(entry.genericName ?? ""),
                comment: String(entry.comment ?? ""),
                execString: String(entry.execString ?? ""),
                icon: String(entry.icon ?? ""),
                glyph: String(entry.glyph ?? ""),
                command: Array.from(entry.command ?? [], value => String(value ?? "")),
                runInTerminal: !!entry.runInTerminal,
                workingDirectory: String(entry.workingDirectory ?? "")
            };
            byId[item.id] = item;
            plain.push(item);
        }

        root.byId = byId;
        root.allEntries = plain;
        root.rank();
    }

    function rank() {
        if (!root.active)
            return;
        const history = {};
        for (const id of Object.keys(root.history ?? {})) {
            const item = root.history[id] ?? {};
            history[id] = {
                count: Number(item.count) || 0,
                last: Number(item.last) || 0
            };
        }

        const dayMs = Number(root.cfg.omnibox.historyDayMs) || 0;
        const recencyDays = Number(root.cfg.omnibox.historyRecencyDays) || 0;
        const historyScore = id => {
            const item = history[id] ?? {};
            const ageDays = dayMs > 0 ? (Date.now() - Number(item.last || 0)) / dayMs : recencyDays;
            return (Number(item.count) || 0) * 4 + Math.max(0, recencyDays - ageDays);
        };
        const q = String(root.query ?? "").trim().toLowerCase();
        const score = entry => {
            if (!entry || typeof entry !== "object")
                return 0;
            const name = String(entry.name ?? "").toLowerCase();
            const genericName = String(entry.genericName ?? "").toLowerCase();
            const comment = String(entry.comment ?? "").toLowerCase();
            const execString = String(entry.execString ?? "").toLowerCase();
            const id = String(entry.id ?? "").toLowerCase();

            let rank = 0;
            if (name === q)
                rank = 1000;
            else if (name.startsWith(q))
                rank = 900;
            else if (genericName.startsWith(q) || id.startsWith(q))
                rank = 760;
            else if (name.includes(q))
                rank = 680;
            else if (genericName.includes(q) || comment.includes(q))
                rank = 520;
            else if (execString.includes(q))
                rank = 420;

            return rank > 0 ? rank + historyScore(entry.id) : 0;
        };

        const byName = (a, b) => String(a.name ?? "").localeCompare(String(b.name ?? ""));
        const ranked = q.length === 0 ? root.allEntries.slice().sort((a, b) => historyScore(b.id) - historyScore(a.id) || byName(a, b)) : root.allEntries.map(entry => ({
                    entry: entry,
                    rank: score(entry)
                })).filter(item => item.rank > 0).sort((a, b) => b.rank - a.rank || byName(a.entry, b.entry)).map(item => item.entry);

        root.entries = ranked;
    }

    function launched(entry) {
        if (!entry || !entry.id)
            return;
        const current = historyFile.adapter.entries ?? {};
        const existing = current[entry.id] ?? {
            count: 0,
            last: 0
        };
        const updated = Object.assign({}, current);
        updated[entry.id] = {
            count: existing.count + 1,
            last: Date.now()
        };
        historyFile.adapter.entries = updated;
        root.history = updated;
        root.rank();
    }

    FileView {
        id: historyFile

        path: `${(Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config")}/quickshell/assets/omnibox/omnibox_history.json`
        watchChanges: true

        onLoaded: {
            root.history = historyFile.adapter.entries ?? {};
            root.rank();
        }
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()

        JsonAdapter {
            property var entries: ({})
        }
    }
}
