pragma Singleton

import QtQuick 6.10
import Quickshell
import Quickshell.Io
import "../.."

// Owns every KDE Connect derivation and write. The bar icon and the panel only
// render this state and call the named actions; the busctl / kdeconnect-cli
// details stay in here and in scripts/kdeconnect.sh.
//
// State is polled (slowly while the panel is closed, faster while it is open)
// instead of monitoring D-Bus, so there is no long-lived process to leak.
// Phone notifications need nothing here: kdeconnectd posts them to the shell's
// own notification server like any other app, and clipboard / file sending are
// left to KDE Connect itself (synced clipboard, Dolphin context menu).
Singleton {
    id: root

    readonly property var kcfg: Config.kdeconnect
    readonly property string script: root.kcfg.script

    property bool daemonUp: false
    property bool loaded: false
    property var devices: []
    property string selectedId: ""
    property string _signature: ""
    property bool pendingRefresh: false

    readonly property var pairedDevices: devices.filter(d => d.paired)
    readonly property var reachableDevices: pairedDevices.filter(d => d.reachable)
    readonly property var nearbyDevices: devices.filter(d => !d.paired && d.reachable)
    readonly property var selectedDevice: pairedDevices.find(d => d.id === selectedId) ?? reachableDevices[0] ?? pairedDevices[0] ?? null
    readonly property bool hasReachable: reachableDevices.length > 0
    readonly property bool hasPairRequest: devices.some(d => d.pairRequestedByPeer)
    readonly property bool refreshing: searchProc.running
    readonly property bool panelOpen: ServiceBar.activePopup === "kdeconnect" && !ServiceBar.popupClosing

    // The action feedback is a short line that replaces the status text for a
    // moment, so nothing pops up and the panel never changes height.
    property string feedback: ""
    property string feedbackId: ""

    Component.onCompleted: root.refresh()

    onPanelOpenChanged: if (panelOpen)
        root.refresh()

    // ---- icons and labels are data, not view formatting ----

    function typeIcon(type: string): string {
        switch (type) {
        case "tablet":
            return "󰓶";
        case "laptop":
            return "󰌢";
        case "desktop":
            return "󰍹";
        case "tv":
            return "󰔂";
        default:
            return "󰄜";
        }
    }

    function batteryIcon(level: int, charging: bool): string {
        const steps = charging ? ["󰢟", "󰢜", "󰂆", "󰂇", "󰂈", "󰢝", "󰂉", "󰢞", "󰂊", "󰂋", "󰂅"] : ["󰂎", "󰁺", "󰁻", "󰁼", "󰁽", "󰁾", "󰁿", "󰂀", "󰂁", "󰂂", "󰁹"];
        return steps[Math.max(0, Math.min(10, Math.round(level / 10)))];
    }

    function signalIcon(strength: int): string {
        const steps = ["󰢿", "󰢼", "󰢽", "󰢾", "󰢾"];
        return steps[Math.max(0, Math.min(4, strength))];
    }

    function statusOf(device) {
        if (!device)
            return "Unavailable";
        if (device.pairRequestedByPeer)
            return "Wants to pair";
        if (device.pairRequested)
            return "Waiting for the phone...";
        if (!device.paired)
            return "Available";
        return device.reachable ? "Connected" : "Out of range";
    }

    function feedbackFor(id: string): string {
        return root.feedbackId === id ? root.feedback : "";
    }

    function select(id: string) {
        root.selectedId = id;
    }

    // ---- state ----

    function _unwrap(value) {
        return value !== null && typeof value === "object" && "data" in value ? value.data : value;
    }

    // busctl --json=short wraps GetAll as {"type":"a{sv}","data":[{key:{type,data}}]}.
    function _dict(raw) {
        if (!raw)
            return ({});
        try {
            const parsed = JSON.parse(raw);
            const data = Array.isArray(parsed.data) ? parsed.data[0] : parsed.data;
            if (!data || typeof data !== "object")
                return ({});
            const out = {};
            for (const key of Object.keys(data))
                out[key] = root._unwrap(data[key]);
            return out;
        } catch (e) {
            return ({});
        }
    }

    function parseState(text: string) {
        const raw = {};
        const order = [];
        let up = false;
        for (const line of text.split("\n")) {
            if (line === "UP") {
                up = true;
                continue;
            }
            const parts = line.split("\t");
            if (parts.length < 3)
                continue;
            const id = parts[1];
            if (!(id in raw)) {
                raw[id] = ({});
                order.push(id);
            }
            raw[id][parts[0]] = root._dict(parts.slice(2).join("\t"));
        }

        const list = [];
        for (const id of order) {
            const dev = raw[id].DEV ?? ({});
            const bat = raw[id].BAT ?? ({});
            const net = raw[id].NET ?? ({});
            // A device can vanish between the id list and its property read.
            if (dev.name === undefined)
                continue;
            list.push({
                id: id,
                name: dev.name,
                type: dev.type ?? "phone",
                reachable: !!dev.isReachable,
                paired: !!(dev.isPaired ?? dev.isTrusted),
                pairRequested: !!dev.isPairRequested,
                pairRequestedByPeer: !!dev.isPairRequestedByPeer,
                battery: typeof bat.charge === "number" && bat.charge >= 0 ? bat.charge : -1,
                charging: !!bat.isCharging,
                netType: net.cellularNetworkType ?? "",
                netStrength: typeof net.cellularNetworkStrength === "number" ? net.cellularNetworkStrength : -1
            });
        }
        list.sort((a, b) => {
            if (a.reachable !== b.reachable)
                return b.reachable - a.reachable;
            return a.name.localeCompare(b.name);
        });
        return {
            up: up,
            devices: list
        };
    }

    function apply(text: string) {
        const result = root.parseState(text);
        root.daemonUp = result.up;
        root.loaded = true;
        // Only replace the list when something changed, so the panel's rows
        // are not rebuilt on every poll.
        const signature = JSON.stringify(result.devices);
        if (signature !== root._signature) {
            root._signature = signature;
            root.devices = result.devices;
        }
        if (root.pendingRefresh) {
            root.pendingRefresh = false;
            root.refresh();
        }
    }

    function refresh() {
        if (stateProc.running) {
            root.pendingRefresh = true;
            return;
        }
        stateProc.running = true;
    }

    // Asks the network to announce itself again; the next poll picks up the result.
    function rescan() {
        if (searchProc.running)
            return;
        searchProc.running = true;
    }

    // ---- actions ----

    property var _queue: []

    function flash(id: string, text: string) {
        root.feedbackId = id;
        root.feedback = text;
        feedbackTimer.restart();
    }

    function _run(device, command, startText, okText, failText) {
        if (!device)
            return;
        root._queue = root._queue.concat([
            {
                command: command,
                deviceId: device.id,
                okText: okText,
                failText: failText
            }
        ]);
        if (startText)
            root.flash(device.id, startText);
        root._next();
    }

    function _next() {
        if (runner.running || root._queue.length === 0)
            return;
        runner.job = root._queue[0];
        root._queue = root._queue.slice(1);
        runner.exec(runner.job.command);
    }

    function _cli(device, ...args) {
        return ["kdeconnect-cli", "-d", device.id].concat(args);
    }

    function _bridge(action: string, device) {
        return ["bash", root.script, action, device.id];
    }

    function ring(device) {
        if (device?.reachable)
            root._run(device, root._cli(device, "--ring"), "", "Ringing...", "Couldn't ring");
    }

    function ping(device) {
        if (device?.reachable)
            root._run(device, root._cli(device, "--ping"), "", "Ping sent", "Ping failed");
    }

    function browse(device) {
        if (device?.reachable)
            root._run(device, root._bridge("browse", device), "Mounting...", "Opening files...", "Couldn't mount (sshfs?)");
    }

    function pair(device) {
        if (device)
            root._run(device, root._cli(device, "--pair"), "Asking the phone...", "Waiting for the phone...", "Pairing failed");
    }

    function unpair(device) {
        if (device)
            root._run(device, root._cli(device, "--unpair"), "", "Unpaired", "Couldn't unpair");
    }

    function acceptPairing(device) {
        if (device)
            root._run(device, root._bridge("accept", device), "", "Paired", "Couldn't accept");
    }

    function rejectPairing(device) {
        if (device)
            root._run(device, root._bridge("reject", device), "", "Declined", "Couldn't decline");
    }

    function openSettings() {
        ServiceExternalApps.openKdeConnectSettings();
    }

    // ---- processes ----

    Process {
        id: stateProc

        command: ["bash", root.script, "state"]

        stdout: StdioCollector {
            onStreamFinished: root.apply(text)
        }

        stderr: StdioCollector {}
    }

    Process {
        id: searchProc

        command: ["kdeconnect-cli", "--refresh"]

        onExited: root.refresh()

        stderr: StdioCollector {}
    }

    Process {
        id: runner

        property var job: null

        onExited: (exitCode, exitStatus) => {
            if (runner.job)
                root.flash(runner.job.deviceId, exitCode === 0 ? runner.job.okText : runner.job.failText);
            root.refresh();
            root._next();
        }

        stderr: StdioCollector {
            onStreamFinished: {
                if (text.trim().length > 0)
                    console.warn("KDE Connect command failed:", text.trim());
            }
        }
    }

    Timer {
        interval: root.panelOpen ? Config.services.polling.kdeconnectOpen : Config.services.polling.kdeconnect
        repeat: true
        running: true
        onTriggered: root.refresh()
    }

    Timer {
        id: feedbackTimer

        interval: root.kcfg.feedbackMs
        onTriggered: {
            root.feedback = "";
            root.feedbackId = "";
        }
    }

    IpcHandler {
        target: "kdeconnect"

        function toggle() {
            ServiceBar.togglePopup("kdeconnect");
        }
        function ring() {
            root.ring(root.selectedDevice);
        }
        function ping() {
            root.ping(root.selectedDevice);
        }
    }
}
