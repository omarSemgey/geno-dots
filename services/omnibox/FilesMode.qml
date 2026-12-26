import QtQuick
import Quickshell
import Quickshell.Io

import "../.."

// File search mode. fd streams lines; they are staged and committed as one
// batch when the process exits so the popup resizes once per result set.
ServiceOmniboxMode {
    id: root

    modeId: "files"
    icon: "󰉋"
    placeholder: "Search files..."
    compact: true

    readonly property var cfg: Config

    property var icons: null
    property var entries: []
    property var staged: []
    property bool searching: false
    property bool pending: false
    property int searchId: 0
    property int runningId: -1

    function refresh() {
        if (root.active)
            root.schedule();
        else
            root.clear();
    }

    function schedule() {
        if (!root.active || root.query.length === 0) {
            root.search();
            return;
        }
        if (searchDebounce.running)
            searchDebounce.restart();
        else
            root.search();
    }

    function expandPathArg(value) {
        const text = String(value);
        const home = Quickshell.env("HOME") ?? "";
        if (text === "~")
            return home;
        if (text.startsWith("~/"))
            return home + text.slice(1);
        return text;
    }

    function clear() {
        root.searchId++;
        root.runningId = -1;
        root.pending = false;
        root.staged = [];
        root.entries = [];
        root.searching = false;
    }

    function flush() {
        if (root.staged.length === 0)
            return;
        const merged = root.entries.slice();
        for (const entry of root.staged) {
            if (!merged.some(item => item.openPath === entry.openPath))
                merged.push(entry);
        }
        root.staged = [];
        const limit = Number(root.cfg.omnibox.fileSearchMaxResults) || 0;
        root.entries = limit > 0 ? merged.slice(0, limit) : merged;
    }

    function search() {
        searchDebounce.stop();
        const command = root.cfg.omnibox.fileSearchCommand ?? [];
        const args = ServiceExternalApps.parseCommand(root.query).map(root.expandPathArg);
        if (!root.active || args.length === 0 || command.length === 0) {
            if (fileProc.running)
                fileProc.running = false;
            root.clear();
            return;
        }
        if (fileProc.running) {
            // Invalidate the in-flight result set so a newer query never
            // flashes the old results when that process exits.
            root.searchId++;
            root.runningId = -1;
            root.pending = true;
            return;
        }
        const id = ++root.searchId;
        root.runningId = id;
        root.staged = [];
        root.entries = [];
        root.searching = true;
        fileProc.environment = ({
                QS_EXCLUDE: String(root.cfg.omnibox.fileSearchExclude ?? ""),
                QS_LIMIT: String(root.cfg.omnibox.fileSearchMaxResults ?? 0),
                QS_HOME: Quickshell.env("HOME") ?? ""
            });
        fileProc.exec(command.concat(args));
    }

    Process {
        id: fileProc

        stdout: SplitParser {
            onRead: data => {
                const path = String(data).trim();
                if (path.length === 0)
                    return;
                const known = root.entries.concat(root.staged);
                if (known.some(entry => entry.openPath === path))
                    return;
                const parts = path.split("/").filter(part => part.length > 0);
                const isDirectory = path.endsWith("/");
                const next = root.staged.slice();
                next.push({
                    id: "file:" + path,
                    name: parts.length > 0 ? parts[parts.length - 1] : path,
                    comment: path,
                    glyph: root.icons ? root.icons.glyph(path, isDirectory) : "󰈤",
                    isDirectory: isDirectory,
                    openPath: path
                });
                root.staged = next;
            }
        }

        onExited: {
            const stale = root.runningId !== root.searchId;
            root.runningId = -1;
            if (!stale) {
                root.flush();
                root.searching = false;
            }
            if (root.pending) {
                root.pending = false;
                root.search();
            }
        }
    }

    Timer {
        id: searchDebounce

        interval: root.cfg.omnibox.fileSearchDebounceMs
        repeat: false
        onTriggered: root.search()
    }
}
