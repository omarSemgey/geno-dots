// Pure CPU work for Lyrics.qml. No network, no QML APIs, no I/O.
//
// Contract:
//   in  { kind: "prepare", requestId: number, key: string,
//         title: string, artist: string }
//   out { kind: "prepared", requestId, key,
//         info: { artist, track, reliable } }
//
//   in  { kind: "pick", requestId: number, key: string, responseText: string,
//         info: { artist, track, reliable }, trackLength: number,
//         maxSongLength: number, maxDurationDiff: number }
//   out { kind: "picked", requestId, key,
//         lines: [{ t: number, text: string }], duration: number }

function norm(s) {
    return String(s || "").toLowerCase().replace(/[^a-z0-9\u00c0-\uffff]+/g, " ").trim();
}

function squash(s) {
    return norm(s).replace(/ /g, "");
}

function cleanTitle(s) {
    return String(s || "")
        .replace(/\([^)]*\)|\[[^\]]*\]/g, "")
        .replace(/\s*[-|]\s*(official|lyrics?|lyric video|audio|video|hd|4k).*$/i, "")
        .replace(/\s{2,}/g, " ")
        .trim();
}

function cleanArtist(s) {
    return String(s || "")
        .replace(/\s*-\s*topic$/i, "")
        .replace(/vevo$/i, "")
        .replace(/\s*official$/i, "")
        .trim();
}

function parseTrack(title, artist) {
    const raw = cleanTitle(title);
    const parts = raw.split(" - ");
    if (parts.length >= 2)
        return {
            artist: parts[0].trim(),
            track: parts.slice(1).join(" - ").trim(),
            reliable: true
        };
    return { artist: cleanArtist(artist), track: raw, reliable: false };
}

function matches(result, info) {
    const rt = squash(result.trackName);
    const t = squash(info.track);
    if (rt.length < 3 || t.length < 3 || !(rt.indexOf(t) !== -1 || t.indexOf(rt) !== -1))
        return false;
    if (info.reliable) {
        const ra = squash(result.artistName);
        const a = squash(info.artist);
        if (!(ra.indexOf(a) !== -1 || a.indexOf(ra) !== -1))
            return false;
    }
    return true;
}

function parseLrc(lrc) {
    const out = [];
    const lines = String(lrc || "").split("\n");

    for (let i = 0; i < lines.length; i++) {
        const raw = lines[i];
        const text = raw.replace(/\[[^\]]*\]/g, "").trim();
        const re = /\[(\d+):(\d+(?:\.\d+)?)\]/g;
        let m;
        while ((m = re.exec(raw)) !== null)
            out.push({ t: Number(m[1]) * 60 + Number(m[2]), text: text });
    }

    out.sort((a, b) => a.t - b.t);
    return out;
}

function pickLyrics(results, info, trackLength, maxSongLength, maxDurationDiff) {
    let best = null;
    let bestDiff = 1e9;

    if (!Array.isArray(results))
        return { lines: [], duration: 0 };

    for (let i = 0; i < results.length; i++) {
        const r = results[i];
        if (!r || !r.syncedLyrics || r.instrumental || !matches(r, info)
                || Number(r.duration) > maxSongLength)
            continue;

        const duration = Number(r.duration) || 0;
        const diff = trackLength > 0 ? Math.abs(duration - trackLength) : 0;
        if (trackLength > 0 && diff > maxDurationDiff)
            continue;
        if (diff < bestDiff) {
            best = r;
            bestDiff = diff;
        }
    }

    return best
        ? { lines: parseLrc(best.syncedLyrics), duration: Number(best.duration) || 0 }
        : { lines: [], duration: 0 };
}

WorkerScript.onMessage = function(message) {
    if (!message)
        return;

    const common = { requestId: message.requestId, key: message.key };

    if (message.kind === "prepare") {
        const info = parseTrack(message.title, message.artist);
        WorkerScript.sendMessage(Object.assign({ kind: "prepared", info: info }, common));
        return;
    }

    if (message.kind === "pick") {
        let results = [];
        try {
            results = JSON.parse(message.responseText);
        } catch (e) {
            results = [];
        }

        const picked = pickLyrics(
            results,
            message.info || { artist: "", track: "", reliable: false },
            Number(message.trackLength) || 0,
            Number(message.maxSongLength) || 360,
            Number(message.maxDurationDiff) || 10
        );
        WorkerScript.sendMessage(Object.assign({
            kind: "picked",
            lines: picked.lines,
            duration: picked.duration
        }, common));
    }
};
