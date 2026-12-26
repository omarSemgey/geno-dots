pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

import "../../workers/qrPayload.js" as QrPayload
import "../.."

// Screen QR scanner state and actions. Payloads stay inside this service and
// reach views only through the safe `view` projection: Wi-Fi passwords and OTP
// secrets are never exposed to cards, notifications, clipboard history or logs.
Singleton {
    id: root

    property string state: "idle" // idle | scanning | result | none | error
    property string message: ""
    property string feedback: ""
    property string payload: ""
    property var result: null
    property var parsed: ({})
    property bool connecting: false

    property string scanOutput: ""
    property string scanErrorOutput: ""

    signal actionFinished

    // One static shell script: the clipboard image is copied to a private temp
    // file and decoded there. No clipboard text is ever interpolated into a
    // command, and no secret payload is written to disk or history.
    readonly property string clipboardScript: ['type=$(wl-paste --list-types 2>/dev/null | grep -m1 "^image/" || true)', '[ -n "$type" ] || exit 3', 'type=${type%%;*}', 'case "$type" in image/png|image/jpeg|image/jpg|image/webp|image/gif|image/bmp) ;; *) exit 3 ;; esac', 'case "$type" in image/jpeg|image/jpg) suffix=.jpg ;; image/webp) suffix=.webp ;; image/gif) suffix=.gif ;; image/bmp) suffix=.bmp ;; *) suffix=.png ;; esac', 'raw=$(mktemp --suffix="$suffix") || exit 0', 'trap \'rm -f "$raw"\' EXIT', 'wl-paste --type "$type" > "$raw" 2>/dev/null || exit 3', '[ -s "$raw" ] || exit 3', 'zbarimg --raw -q "$raw"'].join("\n")

    property bool discardScan: false

    function resetResult() {
        root.payload = "";
        root.result = null;
        root.parsed = ({});
        root.feedback = "";
    }

    function cancel() {
        if (root.state === "scanning") {
            root.discardScan = true;
            clipboardProc.running = false;
        }
        root.state = "idle";
        root.message = "";
        root.resetResult();
    }

    function reset() {
        if (root.connecting)
            return;
        root.cancel();
    }

    function typeLabel(type) {
        return ({
                url: "Web link",
                wifi: "Wi-Fi network",
                otp: "Authenticator",
                email: "Email",
                geo: "Location",
                contact: "Contact",
                event: "Calendar event",
                uri: "Link",
                text: "Text"
            })[type] || "QR code";
    }

    // 20261201T100000Z -> "Tue 1 Dec 2026, 10:00" in local time. A date without a
    // time is an all-day event. Anything unrecognised is shown as it was scanned.
    function icalDate(value) {
        const m = /^(\d{4})(\d{2})(\d{2})(?:T(\d{2})(\d{2})(\d{2})?(Z)?)?$/.exec(String(value ?? ""));
        if (!m)
            return String(value ?? "");
        const hasTime = m[4] !== undefined;
        const date = hasTime ? (m[7] ? new Date(Date.UTC(+m[1], +m[2] - 1, +m[3], +m[4], +m[5], +(m[6] ?? 0))) : new Date(+m[1], +m[2] - 1, +m[3], +m[4], +m[5], +(m[6] ?? 0))) : new Date(+m[1], +m[2] - 1, +m[3]);
        return Qt.formatDateTime(date, hasTime ? "ddd d MMM yyyy, HH:mm" : "ddd d MMM yyyy");
    }

    function parsePayload(classified) {
        switch (classified.type) {
        case "wifi":
            return QrPayload.parseWifi(classified.value);
        case "otp":
            return QrPayload.parseOtp(classified.value);
        case "email":
            return QrPayload.parseEmail(classified.value);
        case "geo":
            return QrPayload.parseGeo(classified.value);
        case "contact":
            return QrPayload.parseContact(classified.value);
        case "event":
            return QrPayload.parseEvent(classified.value);
        default:
            return ({});
        }
    }

    // Public, safe projection used by the result card. There is deliberately
    // no password or secret property here.
    readonly property var view: {
        if (root.state !== "result" || !root.result)
            return {
                state: root.state,
                kind: "",
                busy: false,
                type: "",
                headline: "",
                fields: [],
                primary: "",
                copyAllowed: false,
                warning: "",
                feedback: root.feedback,
                message: root.message
            };
        const type = root.result.type;
        const parsed = root.parsed || {};
        let headline = "";
        let fields = [];
        let primary = "Copy";
        let copyAllowed = true;
        let warning = "";

        if (type === "url") {
            const host = QrPayload.hostOf(root.result.value);
            headline = host.length > 0 ? host : root.result.value;
            fields = [
                {
                    label: "Host",
                    value: host
                },
                {
                    label: "URL",
                    value: root.result.value,
                    long: true
                }
            ];
            primary = "Open";
            warning = QrPayload.isPunycode(host) ? "Punycode host — check the domain carefully" : "";
        } else if (type === "wifi") {
            headline = String(parsed.ssid || "Wi-Fi network");
            fields = [
                {
                    label: "Security",
                    value: String(parsed.security || "None")
                },
                {
                    label: "Hidden",
                    value: parsed.hidden ? "Yes" : ""
                }
            ];
            primary = "Connect";
            copyAllowed = false;
        } else if (type === "otp") {
            headline = String(parsed.issuer || "Authenticator");
            fields = [
                {
                    label: "Issuer",
                    value: String(parsed.issuer || "")
                },
                {
                    label: "Account",
                    value: String(parsed.account || "")
                }
            ];
            primary = "Done";
            copyAllowed = false;
        } else if (type === "email") {
            headline = String(parsed.to || "Email");
            fields = [
                {
                    label: "To",
                    value: String(parsed.to || "")
                },
                {
                    label: "Subject",
                    value: String(parsed.subject || "")
                }
            ];
            primary = "Open";
        } else if (type === "geo") {
            headline = String(parsed.latitude || "") + ", " + String(parsed.longitude || "");
            fields = parsed.valid ? [] : [
                {
                    label: "Latitude",
                    value: String(parsed.latitude || "")
                },
                {
                    label: "Longitude",
                    value: String(parsed.longitude || "")
                }
            ];
            primary = parsed.valid ? "Open" : "Copy";
            warning = parsed.valid ? "" : "Invalid coordinates";
        } else if (type === "contact") {
            headline = String(parsed.name || parsed.org || "Contact");
            fields = [
                {
                    label: "Name",
                    value: String(parsed.name || "")
                },
                {
                    label: "Organization",
                    value: String(parsed.org || "")
                },
                {
                    label: "Phone",
                    value: String(parsed.phone || "")
                },
                {
                    label: "Email",
                    value: String(parsed.email || "")
                }
            ];
        } else if (type === "event") {
            headline = String(parsed.summary || "Calendar event");
            fields = [
                {
                    label: "Starts",
                    value: root.icalDate(parsed.start)
                },
                {
                    label: "Ends",
                    value: root.icalDate(parsed.end)
                },
                {
                    label: "Location",
                    value: String(parsed.location || "")
                }
            ];
        } else {
            headline = type === "uri" ? "Link" : "Text";
            fields = [
                {
                    label: "Payload",
                    value: root.result.value,
                    long: true
                }
            ];
        }

        return {
            state: root.state,
            kind: type,
            busy: root.connecting,
            type: root.typeLabel(type),
            headline: headline,
            fields: fields.filter(field => String(field.value || "").length > 0),
            primary: primary,
            copyAllowed: copyAllowed,
            warning: warning,
            feedback: root.feedback,
            message: ""
        };
    }

    function scanClipboard() {
        if (root.state === "scanning" || root.connecting)
            return;
        root.state = "scanning";
        root.message = "";
        root.resetResult();
        clipboardProc.exec(["sh", "-c", root.clipboardScript]);
    }

    function setResult(raw) {
        const payload = String(raw ?? "").replace(/\r?\n$/, "");
        const classified = QrPayload.classify(payload);
        root.result = classified;
        root.parsed = root.parsePayload(classified);
        // Wi-Fi passwords and OTP secrets never need the raw payload after
        // parsing: Wi-Fi keeps only the fields nmcli needs, and OTP parsing
        // deliberately drops the secret.
        root.payload = classified.type === "wifi" || classified.type === "otp" ? "" : payload;
        root.state = "result";
        root.message = "";
        root.feedback = "";
    }

    function finishClipboardScan(code) {
        const stderr = String(root.scanErrorOutput ?? "");
        const stdout = String(root.scanOutput ?? "");
        root.scanOutput = "";
        root.scanErrorOutput = "";

        if (root.discardScan) {
            root.discardScan = false;
            return;
        }

        if (code === 0 && stdout.trim().length > 0) {
            root.setResult(stdout);
            return;
        }
        root.resetResult();
        if (code === 3) {
            root.state = "none";
            root.message = "No image in clipboard";
            return;
        }
        if (code === 4 || (code === 0 && stdout.trim().length === 0)) {
            root.state = "none";
            root.message = "No QR code found";
            return;
        }
        root.state = "error";
        root.message = /not found|no such file/i.test(stderr) ? "QR scanner tool missing" : "Couldn’t scan QR code";
    }

    function copyToClipboard() {
        if (root.state !== "result" || !root.view.copyAllowed)
            return;
        copyProc.exec(["wl-copy", root.payload]);
        root.actionFinished();
    }

    function connectWifi() {
        if (root.connecting || root.state !== "result" || !root.result || root.result.type !== "wifi")
            return;
        const wifi = root.parsed || {};
        const ssid = String(wifi.ssid ?? "");
        const password = String(wifi.password ?? "");
        if (ssid.length === 0) {
            root.feedback = "Network name missing";
            return;
        }
        if (wifi.security !== "None" && password.length === 0) {
            root.feedback = "Network password missing";
            return;
        }
        const args = ["nmcli", "device", "wifi", "connect", ssid];
        if (password.length > 0)
            args.push("password", password);
        if (wifi.hidden)
            args.push("hidden", "yes");
        root.connecting = true;
        root.feedback = "Connecting to " + ssid + "…";
        connectProc.exec(args);
    }

    function emailTarget() {
        const parsed = root.parsed || {};
        const to = String(parsed.to ?? "");
        if (to.length === 0)
            return "";
        let url = "mailto:" + encodeURIComponent(to);
        const subject = String(parsed.subject ?? "");
        if (subject.length > 0)
            url += "?subject=" + encodeURIComponent(subject);
        return url;
    }

    function primaryAction() {
        if (root.state !== "result" || !root.result)
            return;
        const type = root.result.type;
        if (type === "wifi") {
            root.connectWifi();
            return;
        }
        if (type === "otp") {
            root.actionFinished();
            return;
        }
        if (type === "url") {
            if (QrPayload.isAllowedOpen(root.result.value)) {
                ServiceExternalApps.openPath(root.result.value);
                root.actionFinished();
            }
            return;
        }
        if (type === "email") {
            const target = root.emailTarget();
            if (QrPayload.isAllowedOpen(target)) {
                ServiceExternalApps.openPath(target);
                root.actionFinished();
            }
            return;
        }
        if (type === "geo") {
            const url = String(root.parsed?.url ?? "");
            if (root.parsed?.valid && QrPayload.isAllowedOpen(url)) {
                ServiceExternalApps.openPath(url);
                root.actionFinished();
            }
            return;
        }
        root.copyToClipboard();
    }

    Process {
        id: clipboardProc

        stdinEnabled: false

        stdout: SplitParser {
            onRead: data => {
                if (root.scanOutput.length > 0)
                    root.scanOutput += "\n";
                root.scanOutput += data;
            }
        }

        stderr: SplitParser {
            onRead: data => {
                if (root.scanErrorOutput.length > 0)
                    root.scanErrorOutput += "\n";
                root.scanErrorOutput += data;
            }
        }

        onExited: code => root.finishClipboardScan(code)
    }

    Process {
        id: connectProc

        onExited: code => {
            root.connecting = false;
            root.feedback = code === 0 ? "Connected" : "Connection failed";
        }
    }

    Process {
        id: copyProc
    }
}
