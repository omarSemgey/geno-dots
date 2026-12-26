import QtQuick

import "../.."

// Clipboard-image QR mode. Copy a QR image, then press Ctrl+V in the omnibox
// (or Enter on the row) to decode it. There is no screen selection overlay and
// no text input: the single row is the paste action, and a successful decode
// is replaced by ServiceQr's inline result card.
ServiceOmniboxMode {
    id: root

    modeId: "qr"
    icon: "󰐲"
    placeholder: "Paste QR image, then press Ctrl+V or Enter"
    compact: true

    readonly property var entries: {
        if (!root.active || ServiceQr.state === "idle" || ServiceQr.state === "result")
            return [];
        let detail = "Copy a QR image, then press Ctrl+V or Enter";
        if (ServiceQr.state === "scanning")
            detail = "Reading pasted image…";
        else if (ServiceQr.state === "none" || ServiceQr.state === "error")
            detail = ServiceQr.message + " · press Enter to try again";
        return [
            {
                id: "qr-scan",
                name: "Paste QR image",
                comment: detail,
                glyph: "󰐲",
                qrAction: "scanClipboard"
            }
        ];
    }

    function refresh() {
        if (!root.active)
            ServiceQr.reset();
    }

    // Enter starts the paste read when the mode is still bare, retries after a
    // failed read, and performs the one safe action on the result card. Wi-Fi
    // stays open so the connection feedback remains visible inline.
    function activate(query) {
        if (!root.active)
            return false;
        if (ServiceQr.state !== "result") {
            ServiceQr.scanClipboard();
            return false;
        }
        const type = ServiceQr.result?.type ?? "";
        ServiceQr.primaryAction();
        return type !== "wifi";
    }
}
