import QtQuick

import "../.."

// Pure-binding calculator mode. Every keystroke resolves in the same frame;
// nothing is spawned and no result is computed while the mode is inactive.
ServiceOmniboxMode {
    id: root

    modeId: "calc"
    icon: "󰃬"
    placeholder: "Calculator"
    compact: true

    readonly property var cfg: Config

    readonly property var result: root.active ? root.evaluateExpression(root.query) : null
    readonly property var entries: {
        if (root.result === null)
            return [];
        return [
            {
                id: "calculator-result",
                name: root.result.value,
                comment: root.result.expression,
                glyph: "󰃬",
                copyText: root.result.value
            }
        ];
    }

    function evaluateExpression(expression) {
        const input = String(expression ?? "").trim();
        if (input.length === 0)
            return null;
        const tokens = [];
        let index = 0;
        while (index < input.length) {
            const ch = input[index];
            if (/\s/.test(ch)) {
                index++;
                continue;
            }
            const rest = input.slice(index);
            const number = rest.match(/^(?:\d+(?:\.\d*)?|\.\d+)(?:[eE][+-]?\d+)?/);
            if (number) {
                tokens.push({
                    type: "number",
                    value: Number(number[0]),
                    text: number[0]
                });
                index += number[0].length;
                continue;
            }
            if ("+-*/%^()".indexOf(ch) >= 0) {
                tokens.push({
                    type: "operator",
                    value: ch
                });
                index++;
                continue;
            }
            return null;
        }

        let cursor = 0;
        function peek() {
            return tokens[cursor];
        }
        function parseExpression() {
            let value = parseTerm();
            while (peek() && (peek().value === "+" || peek().value === "-")) {
                const op = tokens[cursor++].value;
                const right = parseTerm();
                value = op === "+" ? value + right : value - right;
            }
            return value;
        }
        function parseTerm() {
            let value = parseUnary();
            while (peek() && (peek().value === "*" || peek().value === "/" || peek().value === "%")) {
                const op = tokens[cursor++].value;
                const right = parseUnary();
                value = op === "*" ? value * right : op === "/" ? value / right : value % right;
            }
            return value;
        }
        function parseUnary() {
            const token = peek();
            if (token && (token.value === "+" || token.value === "-")) {
                cursor++;
                const value = parseUnary();
                return token.value === "-" ? -value : value;
            }
            return parsePower();
        }
        function parsePower() {
            const value = parsePrimary();
            if (peek() && peek().value === "^") {
                cursor++;
                return Math.pow(value, parseUnary());
            }
            return value;
        }
        function parsePrimary() {
            const token = tokens[cursor++];
            if (!token)
                return NaN;
            if (token.type === "number")
                return token.value;
            if (token.value === "(") {
                const value = parseExpression();
                const close = tokens[cursor++];
                if (!close || close.value !== ")")
                    return NaN;
                return value;
            }
            return NaN;
        }

        const value = parseExpression();
        if (cursor !== tokens.length || !isFinite(value))
            return null;
        const factor = Math.pow(10, Math.max(0, Number(root.cfg.omnibox.calculatorPrecision) || 0));
        return {
            value: String(Math.round(value * factor) / factor),
            expression: tokens.map(token => token.text ?? token.value).join(" ")
        };
    }
}
