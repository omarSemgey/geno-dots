// Pure CPU work for Lyrics.qml. No network, no QML APIs, no I/O.
//
// Contract:
//   in  { kind: "prepare", requestId: number, key: string,
//         title: string, artist: string }
//   out { kind: "prepared", requestId, key,
//         info: { candidates: [{ artist, track }], speed } }
//
//   in  { kind: "pick", requestId: number, key: string, responseText: string,
//         info: { candidates, speed }, trackLength: number,
//         maxSongLength: number, maxDurationDiff: number }
//   out { kind: "picked", requestId, key,
//         lines: [{ t: number, text: string }], duration: number }

function fold(s) {
    s = String(s || "");
    s = s.normalize ? s.normalize("NFKC") : s;
    return s.replace(/[\u29f8\u2044\u2215]/g, "/").replace(/[\u2013\u2014]/g, "-");
}

function squash(s) {
    return fold(s).toLowerCase().replace(/[^a-z0-9\u00c0-\u1fff\u3040-\uffff]+/g, "");
}

function cleanPart(s) {
    return String(s || "")
        .replace(/\b(feat\.?|ft\.)\s.*$/i, "")
        .replace(/\b(slowed(\s*(\+|&|and|n)\s*reverb(ed)?)?|reverb(ed)?|sped[\s-]*up|nightcore|432\s*hz|bass\s*boost(ed)?|tik\s*tok version)\b/ig, "")
        .replace(/\b(official\s*)?(music video|lyric video|lyrics video|visuali[sz]er|official video|official audio)\b/ig, "")
        .replace(/\s+(lyrics?|mv|m\/v|hd|4k|60\s*fps)\s*$/i, "")
        .replace(/^[\s\-|\/.+:"']+|[\s\-|\/+:"']+$/g, "")
        .replace(/\s{2,}/g, " ");
}

function cleanArtist(s) {
    return fold(s).replace(/\s*-\s*topic$/i, "").replace(/vevo$/i, "").replace(/\s*official$/i, "").trim();
}

// Uploads that are not from the artist put names in any order, so try several readings.
function parseTrack(title, artist) {
    const raw = fold(title);
    const speed = /slowed/i.test(raw) ? "slow" : (/sped[\s-]*up|nightcore/i.test(raw) ? "fast" : "");
    const quoted = (raw.match(/[\u300c\u300e]([^\u300d\u300f]+)[\u300d\u300f]/) || [])[1];
    let bare = raw.replace(/\([^)]*\)|\[[^\]]*\]|\u3010[^\u3011]*\u3011/g, " ").trim();
    if (!squash(bare))
        bare = raw.replace(/[()\[\]\u3010\u3011]/g, " ");
    const parts = bare.split(/\s+[-|\/]\s+|\s*\|\s*/).map(cleanPart).filter(p => squash(p) && !/^(lyrics?|official|audio|video|mv|hd|4k|60\s*fps|creditless|ending|opening)$/i.test(p));
    const uploader = cleanArtist(artist);
    const known = /unknown artist/i.test(uploader) ? "" : uploader;
    const out = [];
    const add = (a, t) => {
        if (squash(t).length >= 2 && !out.some(c => squash(c.artist) === squash(a) && squash(c.track) === squash(t)))
            out.push({ artist: a, track: t });
    };
    if (quoted) {
        const by = (raw.match(/[\u300d\u300f]\s*by\s+([^(\[|\/]+)/i) || [])[1];
        if (by)
            add(by.trim(), cleanPart(quoted));
        add(known, cleanPart(quoted));
    }
    if (parts.length >= 2) {
        add(parts[0], parts[1]);
        add(parts[1], parts[0]);
    }
    if (parts.length)
        add(known, parts[0]);
    parts.forEach(p => add("", p));
    return { candidates: out, speed: speed };
}

function score(result, info, trackLength, maxDurationDiff) {
    const rt = squash(result.trackName);
    const ra = squash(result.artistName);
    const duration = Number(result.duration) || 0;
    const diff = trackLength > 0 ? Math.abs(duration - trackLength) : 0;
    const ratio = trackLength > 0 && duration > 0 ? trackLength / duration : 1;
    const stretched = info.speed === "slow" ? ratio > 1.03 && ratio < 1.5 : (info.speed === "fast" && ratio > 0.65 && ratio < 0.97);
    let best = null;
    for (const c of info.candidates) {
        const t = squash(c.track);
        const a = squash(c.artist);
        const exact = rt === t;
        const partial = !exact && Math.min(rt.length, t.length) >= 4 && (rt.indexOf(t) !== -1 || t.indexOf(rt) !== -1);
        const byArtist = a.length >= 2 && ra.length >= 2 && (ra.indexOf(a) !== -1 || a.indexOf(ra) !== -1);
        if (!(exact || (partial && byArtist)))
            continue;
        let scale = 1;
        if (diff > maxDurationDiff) {
            if (stretched)
                scale = ratio;
            else if (!(exact && byArtist && diff <= 30))
                continue;
        }
        const value = (exact ? 3 : 1) + (byArtist ? 2 : 0) - Math.min(diff, 30) / 30;
        if (!best || value > best.value)
            best = { value: value, scale: scale };
    }
    return best;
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
    let found = null;
    for (const r of Array.isArray(results) ? results : []) {
        if (!r || !r.syncedLyrics || r.instrumental || Number(r.duration) > maxSongLength)
            continue;
        const s = score(r, info, trackLength, maxDurationDiff);
        if (s && (!best || s.value > best.value)) {
            best = s;
            found = r;
        }
    }
    if (!found)
        return { lines: [], duration: 0 };
    const lines = parseLrc(found.syncedLyrics).map(l => ({ t: l.t * best.scale, text: l.text }));
    return { lines: lines, duration: (Number(found.duration) || 0) * best.scale };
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
            message.info || { candidates: [], speed: "" },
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
