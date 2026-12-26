import QtQuick

import "../.."

// Data unit converter. Everything resolves in the same frame from the shared
// query; no process is spawned and no result is kept while inactive.
//
// Units are case-sensitive and binary:
//   lowercase b = bits, uppercase B = bytes
//   KB/MB/GB and KiB/MiB/GiB both use 1024-based sizes
ServiceOmniboxMode {
    id: root

    modeId: "data"
    icon: "󰓡"
    placeholder: "Convert data"
    compact: true

    readonly property var cfg: Config

    readonly property var result: root.active ? root.convert(root.query) : null
    readonly property var entries: {
        if (!root.result)
            return [];
        return [
            {
                id: "data-conversion-result",
                name: root.result.value,
                comment: root.result.expression,
                glyph: "󰓡",
                copyText: root.result.value
            }
        ];
    }

    function unitFactor(unit) {
        let key = String(unit ?? "").trim().replace(/[\s_-]/g, "");
        if (key.length > 1 && key.endsWith("s"))
            key = key.slice(0, -1);

        const k = 1024;
        const m = k * k;
        const g = m * k;
        const t = g * k;
        const p = t * k;

        // Factors are bytes per unit, so bit units are 1/8 of the matching
        // byte unit. All prefixes are binary (1024-based), not decimal.
        const table = {
            // bits
            b: 1 / 8,
            Kb: k / 8,
            Mb: m / 8,
            Gb: g / 8,
            Tb: t / 8,
            Pb: p / 8,
            kb: k / 8,
            mb: m / 8,
            gb: g / 8,
            tb: t / 8,
            pb: p / 8,
            Kib: k / 8,
            Mib: m / 8,
            Gib: g / 8,
            Tib: t / 8,
            Pib: p / 8,
            kib: k / 8,
            mib: m / 8,
            gib: g / 8,
            tib: t / 8,
            pib: p / 8,
            bit: 1 / 8,
            kbit: k / 8,
            mbit: m / 8,
            gbit: g / 8,
            tbit: t / 8,
            pbit: p / 8,
            kibit: k / 8,
            mebibit: m / 8,
            gibibit: g / 8,
            tebibit: t / 8,
            pebibit: p / 8,

            // bytes
            B: 1,
            KB: k,
            MB: m,
            GB: g,
            TB: t,
            PB: p,
            KiB: k,
            MiB: m,
            GiB: g,
            TiB: t,
            PiB: p,
            byte: 1,
            kilobyte: k,
            megabyte: m,
            gigabyte: g,
            terabyte: t,
            petabyte: p,
            kibibyte: k,
            mebibyte: m,
            gibibyte: g,
            tebibyte: t,
            pebibyte: p
        };
        return table[key];
    }

    function format(value) {
        const digits = Number(root.cfg.omnibox.calculatorPrecision) || 12;
        const rounded = Number(value.toPrecision(digits));
        if (!isFinite(rounded))
            return "";
        return String(rounded);
    }

    function convert(query) {
        const input = String(query ?? "").trim();
        if (input.length === 0)
            return null;
        const match = input.match(/^([+-]?(?:\d+(?:\.\d*)?|\.\d+)(?:[eE][+-]?\d+)?)\s*([a-zA-Z]*)\s*(?:to|in|as|into|->|=>|=)\s*([a-zA-Z]+)$/i);
        if (!match)
            return null;
        const amount = Number(match[1]);
        const from = root.unitFactor(match[2] || "B");
        const to = root.unitFactor(match[3]);
        if (!isFinite(amount) || !from || !to)
            return null;
        const value = root.format(amount * from / to);
        if (value.length === 0)
            return null;
        return {
            value: value,
            expression: input
        };
    }
}
