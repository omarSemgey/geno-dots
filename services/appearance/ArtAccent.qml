pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import "../.."

// One serialized, cached source of cover accents. The scan script, the music
// player and the MPRIS adapter all ask this service instead of spawning their
// own ffmpeg | od pipeline per file.
Singleton {
    id: root

    readonly property string cacheDir: (Quickshell.env("XDG_CACHE_HOME") || Quickshell.env("HOME") + "/.cache") + "/quickshell-player"
    readonly property string cacheFile: root.cacheDir + "/art-accents-v2.json"

    // key -> six digit hex string. Bumping `version` makes every consumer's
    // accentFor() binding re-evaluate when an extraction finishes.
    property var cache: ({})
    property var diskCache: ({})
    property var pending: ({})
    property var queuedKeys: ({})
    property int version: 0

    property var queue: []

    // A few small ffmpeg jobs in parallel fill the accent cache much faster
    // after a fresh scan. One slot = one Process, and a job belongs to exactly
    // one slot until its stdout or exit handler finishes it.
    readonly property int maxWorkers: 3
    property var activeJobs: [null, null, null]
    property bool writeQueued: false

    function keyFor(art) {
        if (!art)
            return "";
        let path = art;
        // Only local files can be sampled by the extractor. MPRIS data: and
        // http(s): covers are decoded by the image item, not by ffmpeg.
        const scheme = /^([a-zA-Z][a-zA-Z0-9+.-]*):/.exec(path);
        if (scheme && scheme[1].toLowerCase() !== "file")
            return "";
        if (path.indexOf("file://") === 0)
            path = path.slice(7);
        const cut = path.indexOf("?");
        if (cut >= 0)
            path = path.slice(0, cut);
        try {
            return decodeURIComponent(path);
        } catch (e) {
            return path;
        }
    }

    function hue(s) {
        let h = 0;
        const str = String(s || "");
        for (let i = 0; i < str.length; i++)
            h = (h * 31 + str.charCodeAt(i)) % 360;
        return h;
    }

    function makeAccent(hex, seed) {
        const c = hex && hex.length === 6 ? Qt.color("#" + hex) : Qt.hsla(hue(seed) / 360, 0.5, 0.4, 1);
        // A near-monochrome cover can still have a slight color cast. HSL
        // saturation alone is lightness-coupled, so gating on it flattened
        // plenty of genuinely colorful covers to gray. Use actual RGB chroma
        // to spot true near-grays instead, and boost everything else.
        const raw = c.hslSaturation;
        const chroma = Math.max(c.r, c.g, c.b) - Math.min(c.r, c.g, c.b);
        const s = chroma < 0.03 ? raw * 0.35 : Math.min(1, raw * 1.5 + 0.1);
        return Qt.hsla(Math.max(0, c.hslHue), s, Math.max(0.35, Math.min(0.6, c.hslLightness)), 1);
    }

    // Returns a color immediately; queues a one-time extraction when unknown.
    // Queue mutation is deferred: doing it here would write QML properties
    // while this function is being evaluated as part of a caller's binding.
    function accentFor(art, seed, fallback) {
        const version = root.version; // dependency for every caller
        const key = root.keyFor(art);
        const base = fallback || Config.palette.accent;
        if (!key)
            return base;
        const hex = root.cache[key];
        if (hex)
            return root.makeAccent(hex, seed);
        if (!root.queuedKeys[key])
            Qt.callLater(() => root.enqueue(key));
        return base;
    }

    function enqueue(key) {
        if (!key || root.queuedKeys[key] || root.cache[key])
            return;
        root.queuedKeys = Object.assign({}, root.queuedKeys, {
            [key]: true
        });
        root.pending = Object.assign({}, root.pending, {
            [key]: true
        });
        root.queue = root.queue.concat([
            {
                key: key,
                path: key
            }
        ]);
        root.pump();
    }

    function isKnown(art) {
        const version = root.version;
        return root.cache[root.keyFor(art)] !== undefined;
    }

    function processAt(slot) {
        return slot === 0 ? extractorA : slot === 1 ? extractorB : extractorC;
    }

    function pump() {
        for (let slot = 0; slot < root.maxWorkers; slot++) {
            if (root.activeJobs[slot] || root.queue.length === 0)
                continue;
            const job = root.queue[0];
            root.queue = root.queue.slice(1);
            const jobs = root.activeJobs.slice();
            jobs[slot] = job;
            root.activeJobs = jobs;
            const proc = root.processAt(slot);
            proc.job = job;
            proc.exec(["bash", "-c", "set -o pipefail; magick -limit thread 1 \"$1\" -auto-orient -background white -alpha remove -alpha off -colorspace sRGB -filter point -resize 64x64! +dither -colors 16 -depth 8 -format %c histogram:info:- 2>/dev/null | awk 'match($0, /\\([0-9]+,[0-9]+,[0-9]+\\)/){n=$1+0;t=substr($0,RSTART+1,RLENGTH-2);split(t,c,\",\");r=c[1]+0;g=c[2]+0;b=c[3]+0;if(n>topN){topN=n;tr=r;tg=g;tb=b}mx=r;if(g>mx)mx=g;if(b>mx)mx=b;mn=r;if(g<mn)mn=g;if(b<mn)mn=b;if(mx<40||mn>230)next;sat=(mx-mn)/mx;score=n*(0.5+3*sat);if(score>best){best=score;rr=r;gg=g;bb=b}}END{if(best>0)printf \"%02x%02x%02x\\n\",rr,gg,bb;else if(topN>0)printf \"%02x%02x%02x\\n\",tr,tg,tb}'", "_", job.path]);
        }
    }

    // Coalesce parallel finishes into one cache write so no slot can overwrite
    // another slot's result with a stale snapshot.
    function queueWrite() {
        if (root.writeQueued)
            return;
        root.writeQueued = true;
        Qt.callLater(() => {
            root.writeQueued = false;
            accentWriter.setText(JSON.stringify(root.diskCache));
        });
    }

    function finish(slot, hex) {
        const jobs = root.activeJobs.slice();
        const job = jobs[slot];
        if (!job)
            return;
        jobs[slot] = null;
        root.activeJobs = jobs;

        const pending = Object.assign({}, root.pending);
        delete pending[job.key];
        root.pending = pending;

        const queued = Object.assign({}, root.queuedKeys);
        delete queued[job.key];
        root.queuedKeys = queued;

        const clean = String(hex || "").trim();
        if (clean.length === 6) {
            const next = Object.assign({}, root.cache, {
                [job.key]: clean
            });
            const disk = Object.assign({}, root.diskCache, {
                [job.key]: clean
            });
            root.cache = next;
            root.diskCache = disk;
            root.version++;
            root.queueWrite();
        }
        root.pump();
    }

    Process {
        id: ensureDir
        command: ["mkdir", "-p", root.cacheDir]
    }

    FileView {
        id: accentFile
        path: root.cacheFile

        onLoaded: {
            try {
                const parsed = JSON.parse(text());
                if (parsed && typeof parsed === "object")
                    root.diskCache = parsed;
            } catch (e) {
                root.diskCache = {};
            }
            const next = Object.assign({}, root.diskCache, root.cache);
            root.cache = next;
            root.version++;
        }
        onLoadFailed: err => {
            if (err === FileViewError.FileNotFound)
                return;
            root.diskCache = {};
        }
    }

    FileView {
        id: accentWriter
        path: root.cacheFile
    }

    Process {
        id: extractorA
        property var job: null
        stdout: StdioCollector {
            onStreamFinished: {
                if (root.activeJobs[0] === extractorA.job)
                    root.finish(0, text);
            }
        }
        onExited: {
            if (root.activeJobs[0] === extractorA.job)
                root.finish(0, "");
        }
    }

    Process {
        id: extractorB
        property var job: null
        stdout: StdioCollector {
            onStreamFinished: {
                if (root.activeJobs[1] === extractorB.job)
                    root.finish(1, text);
            }
        }
        onExited: {
            if (root.activeJobs[1] === extractorB.job)
                root.finish(1, "");
        }
    }

    Process {
        id: extractorC
        property var job: null
        stdout: StdioCollector {
            onStreamFinished: {
                if (root.activeJobs[2] === extractorC.job)
                    root.finish(2, text);
            }
        }
        onExited: {
            if (root.activeJobs[2] === extractorC.job)
                root.finish(2, "");
        }
    }

    Component.onCompleted: {
        ensureDir.exec(["mkdir", "-p", root.cacheDir]);
        accentFile.reload();
    }
}
