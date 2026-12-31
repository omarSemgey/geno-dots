pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick
import "../.."

Singleton {
    id: root

    property bool active: true

    property bool online: false
    property bool internetOff: false
    property real latency: 0
    property real jitter: 0
    property real packetLoss: 0
    property string quality: "unknown"
    readonly property int qualityScore: ({
            good: 100,
            poor: 60,
            bad: 25
        })[quality] ?? 0
    readonly property string speedLabel: downloadKBps >= 1024 ? (downloadKBps / 1024).toFixed(1) + "MB/s" : Math.round(downloadKBps) + "KB/s"
    readonly property real speedValue: Math.min(downloadKBps, 100)

    // Vpn.qml is authoritative for VPN state.
    readonly property bool vpnOn: ServiceVpn.vpnOn
    readonly property string vpnName: ServiceVpn.vpnName

    property real downloadKBps: 0
    property real lastRxBytes: 0
    property real lastRxTime: 0
    property string activeInterface: ""

    property int badStreak: 0
    property int goodStreak: 0
    property bool badAlerted: false
    property int failCount: 0
    readonly property int failThreshold: 3
    readonly property int qualityStreak: 5
    readonly property var notifyIcons: Config.notifications.internetIcons

    Component.onCompleted: {
        checkInternet();
        updateInterface();
        updateNetworkSpeed();
    }

    // NetworkManager emits connectivity changes, so "off" does not have to wait
    // for several slow ping rounds plus the polling timer.
    Connections {
        target: ServiceNetwork

        function onMonitorLine(line) {
            root.handleMonitorLine(line);
        }
    }

    function markOffline(reason) {
        if (internetOff && !online)
            return;
        failCount = root.failThreshold;
        latency = 0;
        jitter = 0;
        packetLoss = 100;
        online = false;
        quality = "offline";
        badAlerted = false;
        badStreak = 0;
        goodStreak = 0;
        if (!internetOff) {
            internetOff = true;
            notify("critical", "Internet is off", reason ?? "No internet connection", "off");
        }
    }

    function handleMonitorLine(line) {
        const text = String(line ?? "");
        const match = text.match(/connectivity:\s*([a-z-]+)/i);
        if (match) {
            const state = match[1].toLowerCase();
            if (state === "full") {
                updateInterface();
                checkInternet();
            } else if (state === "none" || state === "limited" || state === "portal") {
                markOffline("Network connectivity: " + state);
            }
            return;
        }
        if (/\bstate:\s*(disconnected|deactivating|unavailable|failed)\b/i.test(text)) {
            updateInterface();
            checkInternet();
        }
    }

    function notify(urgency, title, body, iconState) {
        const prefix = root.notifyIcons?.iconTokenPrefix ?? "";
        const icon = iconState && prefix ? prefix + iconState : "";
        let sound = "";
        if (iconState === "off")
            sound = Config.paths.notifInternetOffSound;
        else if (String(title).includes("back on"))
            sound = Config.paths.notifInternetOnSound;
        ServiceExternalApps.notify(title, body, urgency, icon, sound);
    }

    function checkInternet() {
        if (!pingProc.running)
            pingProc.running = true;
    }
    function updateInterface() {
        if (!interfaceProc.running)
            interfaceProc.running = true;
    }
    function updateNetworkSpeed() {
        if (!networkSpeedProc.running)
            networkSpeedProc.running = true;
    }

    function classify(loss, avg, mdev) {
        if (loss >= 50 || avg >= 500)
            return "bad";
        if (loss >= 10 || avg >= 200 || mdev >= 100)
            return "poor";
        return "good";
    }

    function handleResult(reachable, loss, avg, mdev) {
        if (reachable) {
            failCount = 0;
            online = true;
            latency = avg;
            jitter = mdev;
            packetLoss = loss;

            const newQuality = classify(loss, avg, mdev);
            const wasOff = internetOff;
            quality = newQuality;
            internetOff = false;

            badStreak = newQuality === "bad" ? badStreak + 1 : 0;
            goodStreak = newQuality === "good" ? goodStreak + 1 : 0;

            if (wasOff)
                notify("normal", "Internet is back on", "Connection restored (" + Math.round(avg) + " ms)", "good");

            if (!badAlerted && badStreak >= qualityStreak) {
                badAlerted = true;
                notify("normal", "Internet is bad", Math.round(loss) + "% packet loss, " + Math.round(avg) + " ms latency", "bad");
            } else if (badAlerted && goodStreak >= qualityStreak) {
                badAlerted = false;
                notify("normal", "Internet is good again", Math.round(avg) + " ms latency", "good");
            }
        } else {
            failCount++;
            latency = 0;
            jitter = 0;
            packetLoss = 100;

            if (failCount >= failThreshold) {
                online = false;
                quality = "offline";
                badAlerted = false;
                badStreak = 0;
                goodStreak = 0;
                if (!internetOff) {
                    internetOff = true;
                    notify("critical", "Internet is off", "No internet connection", "off");
                }
            }
        }
    }

    Process {
        id: pingProc
        command: ["/bin/sh", "-c", "out=$(ping -c 2 -i 0.2 -W 1 -q 1.1.1.1 2>&1) || out=$(ping -c 2 -i 0.2 -W 1 -q 8.8.8.8 2>&1); echo \"$out\""]
        stdout: StdioCollector {
            onStreamFinished: {
                const lossMatch = text.match(/([0-9.]+)% packet loss/);
                const rttMatch = text.match(/= ([0-9.]+)\/([0-9.]+)\/([0-9.]+)\/([0-9.]+)/);
                if (lossMatch && rttMatch && parseFloat(lossMatch[1]) < 100)
                    root.handleResult(true, parseFloat(lossMatch[1]), parseFloat(rttMatch[2]), parseFloat(rttMatch[4]));
                else
                    root.handleResult(false, 100, 0, 0);
            }
        }
    }

    Process {
        id: interfaceProc
        command: ["/bin/sh", "-c", "ip route get 1.1.1.1 | sed -n 's/.* dev \\([^ ]*\\).*/\\1/p'"]
        stdout: StdioCollector {
            onStreamFinished: {
                const next = text.trim();
                if (next !== root.activeInterface) {
                    root.activeInterface = next;
                    root.lastRxBytes = 0;
                }
            }
        }
    }

    Process {
        id: networkSpeedProc
        command: ["/bin/sh", "-c", "iface=\"$QS_IFACE\"; if [ -z \"$iface\" ]; then iface=$(ip route get 1.1.1.1 | sed -n 's/.* dev \\([^ ]*\\).*/\\1/p'); fi; grep \"^ *$iface:\" /proc/net/dev"]
        environment: ({
                QS_IFACE: root.activeInterface
            })
        stdout: StdioCollector {
            onStreamFinished: {
                const line = text.trim();
                if (!line) {
                    root.downloadKBps = 0;
                    root.lastRxBytes = 0;
                    return;
                }

                const parts = line.split(":");
                if (parts.length !== 2)
                    return;
                const values = parts[1].trim().split(/\s+/);
                if (values.length > 0) {
                    const rxBytes = Number(values[0]);
                    // Divide by the real time between reads, so the value is per second whatever the polling interval is.
                    const now = Date.now();
                    const seconds = (now - root.lastRxTime) / 1000;
                    root.downloadKBps = root.lastRxBytes > 0 && seconds > 0 ? Math.max(0, (rxBytes - root.lastRxBytes) / 1024 / seconds) : 0;
                    root.lastRxTime = now;
                    root.lastRxBytes = rxBytes;
                }
            }
        }
    }

    Timer {
        interval: Config.services.polling.networkStatus
        repeat: true
        running: root.active
        onTriggered: {
            checkInternet();
            updateInterface();
        }
    }

    Timer {
        interval: Config.services.polling.networkSpeed
        repeat: true
        running: root.active
        onTriggered: updateNetworkSpeed()
    }
}
