// Systemd worker. Parsing thousands of journal lines, classifying them and collapsing
// repeats all happens here, so opening the panel never stalls the shell.
//
// Messages in:
//   { type: "logs",     seq, unit, text }  text = `journalctl -o json` of one unit
//   { type: "activity", seq, text }        text = `journalctl -o json` with only the unit fields
//   { type: "states",   seq, text }        text = `systemctl show --property=Id,StateChangeTimestamp`
//
// Replies:
//   { type: "logs",     seq, unit, entries, counts }
//   { type: "activity", seq, map }         unit -> ms of its newest journal line
//   { type: "states",   seq, map }         unit -> ms of its last state change

const ANSI_RE = /\u001b\[[0-9;?]*[ -\/]*[@-~]/g

// Words that mean something went wrong. Matched on whole words so "failover" stays quiet.
const ERROR_RE = /\b(error|errors|fail|failed|failing|failure|fatal|panic|segfault|segmentation fault|core dumped|coredump|exception|traceback|crashed|crash|denied|refused|timed out|unreachable|killed|aborted|corrupt|corrupted|repeated too quickly)\b/i
const NO_ERROR_RE = /\b(no|0|zero|without)\s+(errors?|failures?)\b/i

const WARN_RE = /\b(warn|warning|warnings|deprecated|retry|retrying|degraded|could not|couldn't|cannot|can't|unable to|not found|missing|ignored|ignoring|stale|scheduled restart job|stop job is running)\b/i

const OK_START_RE = /^(started|finished|reached target|listening on|mounted|activated|reloaded|succeeded)\b/i
const OK_ANY_RE = /(deactivated successfully|succeeded|completed successfully|successfully|\bsuccess\b|\bsuccessful\b|status=0\/SUCCESS|\bconnected\b|\bready\b)/i
const NEGATED_RE = /\b(not|never|no longer|isn't|wasn't|aren't|failed to|unable to)\b/i

const EXIT_STATUS_RE = /\bstatus=(\d+)\//

function decodeMessage(m) {
    if (m === null || m === undefined)
        return "(message too long to show)"

    let s
    if (typeof m === "string") {
        s = m
    } else if (Array.isArray(m)) {
        // journalctl prints non-UTF-8 / binary messages as an array of bytes.
        let raw = ""
        for (let i = 0; i < m.length; i++)
            raw += String.fromCharCode(m[i])
        try {
            s = decodeURIComponent(escape(raw))
        } catch (e) {
            s = raw
        }
    } else {
        s = String(m)
    }

    return s.replace(ANSI_RE, "").replace(/\t/g, "    ").replace(/\s+$/, "")
}

function classify(msg, priority) {
    if (priority <= 3)
        return "error"

    const status = msg.match(EXIT_STATUS_RE)
    if (status && status[1] !== "0")
        return "error"

    if (ERROR_RE.test(msg) && !NO_ERROR_RE.test(msg))
        return "error"

    if (priority === 4 || WARN_RE.test(msg))
        return "warning"

    if (OK_START_RE.test(msg))
        return "success"

    if (OK_ANY_RE.test(msg) && !NEGATED_RE.test(msg))
        return "success"

    return "info"
}

function parseLogs(text) {
    const entries = []
    const counts = { all: 0, error: 0, warning: 0, success: 0, info: 0 }
    const lines = String(text || "").split("\n")

    for (let i = 0; i < lines.length; i++) {
        const line = lines[i]
        if (line.length < 2)
            continue

        let o
        try {
            o = JSON.parse(line)
        } catch (e) {
            continue
        }

        const msg = decodeMessage(o.MESSAGE)
        if (msg.length === 0)
            continue

        let priority = parseInt(o.PRIORITY, 10)
        if (isNaN(priority))
            priority = 6

        const level = classify(msg, priority)
        const t = Number(o.__REALTIME_TIMESTAMP) / 1000

        counts.all++
        counts[level]++

        // The same line over and over becomes one row with a counter.
        const last = entries.length > 0 ? entries[entries.length - 1] : null
        if (last && last.level === level && last.msg === msg) {
            last.n++
            last.tEnd = t
            continue
        }

        entries.push({ kind: "line", t: t, tEnd: t, level: level, msg: msg, n: 1 })
    }

    return { entries: entries, counts: counts }
}

function unitNames(o) {
    const keys = ["_SYSTEMD_UNIT", "UNIT", "_SYSTEMD_USER_UNIT", "USER_UNIT"]
    const out = []
    for (let k = 0; k < keys.length; k++) {
        const v = o[keys[k]]
        if (typeof v === "string") {
            out.push(v)
        } else if (Array.isArray(v)) {
            for (let i = 0; i < v.length; i++)
                if (typeof v[i] === "string")
                    out.push(v[i])
        }
    }
    return out
}

function parseActivity(text) {
    const map = {}
    const lines = String(text || "").split("\n")

    for (let i = 0; i < lines.length; i++) {
        const line = lines[i]
        if (line.length < 2)
            continue

        let o
        try {
            o = JSON.parse(line)
        } catch (e) {
            continue
        }

        const t = Number(o.__REALTIME_TIMESTAMP) / 1000
        if (!isFinite(t))
            continue

        const names = unitNames(o)
        for (let n = 0; n < names.length; n++) {
            const name = names[n]
            if (name.indexOf(".service") !== name.length - 8)
                continue
            if (!(map[name] >= t))
                map[name] = t
        }
    }

    return map
}

const UTC_RE = /(\d{4})-(\d{2})-(\d{2}) (\d{2}):(\d{2}):(\d{2})/

function parseStates(text) {
    const map = {}
    const blocks = String(text || "").split(/\n\s*\n/)

    for (let b = 0; b < blocks.length; b++) {
        const lines = blocks[b].split("\n")
        let id = ""
        let stamp = ""
        for (let i = 0; i < lines.length; i++) {
            if (lines[i].indexOf("Id=") === 0)
                id = lines[i].slice(3).trim()
            else if (lines[i].indexOf("StateChangeTimestamp=") === 0)
                stamp = lines[i].slice(21)
        }

        const m = UTC_RE.exec(stamp)
        if (!id || !m)
            continue

        map[id] = Date.UTC(Number(m[1]), Number(m[2]) - 1, Number(m[3]), Number(m[4]), Number(m[5]), Number(m[6]))
    }

    return map
}

WorkerScript.onMessage = function (message) {
    if (!message)
        return

    if (message.type === "logs") {
        const result = parseLogs(message.text)
        WorkerScript.sendMessage({
            type: "logs",
            seq: message.seq,
            unit: message.unit,
            entries: result.entries,
            counts: result.counts
        })
    } else if (message.type === "activity") {
        WorkerScript.sendMessage({ type: "activity", seq: message.seq, map: parseActivity(message.text) })
    } else if (message.type === "states") {
        WorkerScript.sendMessage({ type: "states", seq: message.seq, map: parseStates(message.text) })
    }
}
