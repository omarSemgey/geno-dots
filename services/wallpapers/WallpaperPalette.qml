pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import "../.."

// The colors matugen would give a wallpaper (and each of its source colors), without applying anything.
// `wallpaper-cache palette` makes them (and keeps them on disk), a few at a time in the background.
//   colors(path, index) -> {primary: "#...", ...} or null (not known yet / no such source color)
//   resolvedColors(path, index) -> colors(index) with color 0 as fallback
//   variants(path) -> only the source colors that really differ
// Prefetch timing and speculative neighbour requests are owned here, not in the view.
Singleton {
    id: root

    readonly property int workers: 3
    property int version: 0

    property var cache: ({}) // "path#index" -> colors, or false when there is no such source color
    property var pending: ({})
    property var queue: []
    property var workerPool: []

    function key(path, index) {
        return path + "#" + index;
    }

    function colors(path, index) {
        const v = version; // makes whatever calls this follow `version`
        const c = cache[key(path, index)];
        return c ? c : null;
    }

    function resolvedColors(path, index) {
        const v = version;
        return colors(path, index) || colors(path, 0) || null;
    }

    function variants(path) {
        const v = version;
        if (!path)
            return [];
        const out = [];
        const seen = ({});
        for (let i = 0; i < 4; i++) {
            const c = colors(path, i);
            if (!c)
                continue;
            const k = String(c.primary).toLowerCase();
            if (seen[k])
                continue;
            seen[k] = true;
            out.push({
                index: i,
                colors: c
            });
        }
        return out;
    }

    function request(path, index, low) {
        if (!path)
            return;
        const k = key(path, index);
        if (k in cache || pending[k])
            return;
        pending[k] = true;
        const job = {
            path: path,
            index: index,
            key: k
        };
        if (low)
            queue.push(job);
        else
            queue.unshift(job);
        while (queue.length > 24)
            delete pending[queue.pop().key]; // fast scrolling: the oldest requests are not needed any more
        pump();
    }

    function pump() {
        for (let i = 0; i < root.workerPool.length && queue.length > 0; i++) {
            const w = root.workerPool[i];
            if (w && !w.busy)
                w.start(queue.shift());
        }
    }

    function finish(job, text, exitCode, errorText) {
        if (exitCode !== 0) {
            delete pending[job.key];
            console.warn("Wallpaper palette: generation failed (exit " + exitCode + ")" + (errorText ? ": " + errorText.trim().slice(0, 300) : ""));
            pump();
            return;
        }
        try {
            const parsed = JSON.parse(text);
            if (!parsed || typeof parsed !== "object" || !parsed.primary)
                throw new Error("Matugen returned an invalid palette");
            cache[job.key] = parsed;
            delete pending[job.key];
            version++;
            pump();
        } catch (e) {
            // Do not cache a transient/invalid response as `false`: that would
            // make this wallpaper/variant permanently unrequestable this run.
            delete pending[job.key];
            console.warn("Wallpaper palette: " + e.message);
            pump();
        }
    }

    function currentItem() {
        return ServiceWallpapers.itemAt(ServicePopupController.selected("wallpaper"));
    }

    function schedulePrefetch() {
        fetchTimer.restart();
        settleTimer.restart();
    }

    function prefetchStartup() {
        const items = ServiceWallpapers.items;
        const limit = Math.min(6, items.length);
        for (let i = 0; i < limit; i++)
            request(items[i].path, 0, true);
        const current = root.currentItem();
        if (current)
            request(current.path, 0, false);
    }

    Component.onCompleted: {
        root.workerPool = [worker0, worker1, worker2];
        root.prefetchStartup();
    }

    Connections {
        target: ServiceWallpapers
        function onItemsChanged() {
            root.schedulePrefetch();
        }
    }

    // The colors of the selected wallpaper are asked for as soon as the selection stops flying by...
    Timer {
        id: fetchTimer
        interval: Config.wallpaperSelector.fetchDelayMs
        onTriggered: {
            const c = root.currentItem();
            if (c)
                root.request(c.path, 0, false);
        }
    }

    // ...and once it stays, the other source colors and the neighbours' colors are asked for too.
    Timer {
        id: settleTimer
        interval: Config.wallpaperSelector.settleDelayMs
        onTriggered: {
            const c = root.currentItem();
            if (!c)
                return;
            for (let i = 1; i < 4; i++)
                root.request(c.path, i, true);
            const selected = ServicePopupController.selected("wallpaper");
            for (const d of [1, -1, 2, -2]) {
                const n = ServiceWallpapers.itemAt(selected + d);
                if (n)
                    root.request(n.path, 0, true);
            }
        }
    }

    component PaletteWorker: Process {
        id: w

        property var job: null
        property string out: ""
        property bool gotOut: false
        property bool gotError: false
        property bool gotExit: false
        property int exitCode: -1
        property string errorOutput: ""
        readonly property bool busy: job !== null

        function start(j) {
            job = j;
            out = "";
            gotOut = false;
            gotError = false;
            gotExit = false;
            exitCode = -1;
            errorOutput = "";
            exec(["wallpaper-cache", "palette", j.path, String(j.index)]);
        }

        function maybeDone() {
            if (!gotOut || !gotError || !gotExit)
                return;
            const j = job;
            const code = exitCode;
            const error = errorOutput;
            job = null;
            root.finish(j, out, code, error);
        }

        stdout: StdioCollector {
            onStreamFinished: {
                w.out = text;
                w.gotOut = true;
                w.maybeDone();
            }
        }
        stderr: StdioCollector {
            onStreamFinished: {
                w.errorOutput = text;
                w.gotError = true;
                w.maybeDone();
            }
        }
        onExited: code => {
            w.exitCode = code;
            w.gotExit = true;
            w.maybeDone();
        }
    }

    PaletteWorker {
        id: worker0
    }
    PaletteWorker {
        id: worker1
    }
    PaletteWorker {
        id: worker2
    }
}
