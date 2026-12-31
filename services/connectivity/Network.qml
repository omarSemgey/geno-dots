pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick
import "../.."

Singleton {
    id: root

    // nmcli monitor only emits when NetworkManager state actually changes.
    signal monitorLine(string line)

    readonly property list<AccessPoint> networks: []
    readonly property AccessPoint active: networks.find(n => n.active) ?? null
    readonly property var sortedNetworks: [...networks].sort((a, b) => {
        if (a.active !== b.active)
            return b.active - a.active;
        return b.strength - a.strength;
    })
    readonly property bool noNetworks: sortedNetworks.length === 0

    // Signal icons are data, not view formatting: the panel and any other
    // consumer render the value the service derives from the AP strength.
    function signalIcon(strength: int): string {
        if (strength >= 75)
            return "󰤨";
        if (strength >= 50)
            return "󰤥";
        if (strength >= 25)
            return "󰤢";
        return "󰤟";
    }

    property bool wifiEnabled: true
    readonly property bool scanning: rescanProc.running

    readonly property bool connected: active !== null
    readonly property string ssid: active?.ssid ?? "Not Connected"
    readonly property int signalStrength: active?.strength ?? 0

    property var savedNetworks: []

    property bool pollingActive: true

    // Wi-Fi sharing: read the saved key on demand, build the WIFI: URI and let
    // qrencode render it once. Nothing runs unless the QR button is pressed.
    property string qrSsid: ""
    property string wifiQrText: ""
    property int wifiQrVersion: 0
    readonly property string wifiQrFile: Config.paths.wifiQrCacheFile
    readonly property url wifiQrUrl: "file://" + wifiQrFile

    // The QR view is a state of this service: the panel binds to these values
    // and never builds a payload, path or image URL itself.
    property bool qrOpen: false
    property url qrImageSource: ""

    function openWifiQr() {
        if (!connected)
            return;
        qrOpen = true;
        qrImageSource = "";
        wifiQrText = "";
        generateWifiQr(ssid);
    }

    function closeWifiQr() {
        // The image encodes the password, so don't leave it in /tmp.
        if (wifiQrText !== "")
            Quickshell.execDetached(["rm", "-f", Config.paths.wifiQrCacheFile]);
        qrOpen = false;
        qrImageSource = "";
        wifiQrText = "";
        qrSsid = "";
    }

    function reloadWifiQrImage() {
        qrImageSource = "";
        Qt.callLater(() => {
            if (qrOpen)
                qrImageSource = wifiQrUrl;
        });
    }

    onConnectedChanged: {
        if (!connected)
            closeWifiQr();
    }

    // The QR view is a transient state of the WiFi panel. Leaving the panel
    // for any reason (same icon, outside click, Escape or switching panels)
    // starts the next visit on the network list again.
    Connections {
        target: ServiceBar

        function onActivePopupChanged() {
            if (ServiceBar.activePopup !== "network")
                root.closeWifiQr();
        }

        function onPopupClosingChanged() {
            if (ServiceBar.popupClosing)
                root.closeWifiQr();
        }
    }

    function escapeQr(value) {
        return String(value ?? "").replace(/\\/g, "\\\\").replace(/;/g, "\\;").replace(/,/g, "\\,").replace(/:/g, "\\:").replace(/"/g, '\\"');
    }

    function buildWifiPayload(ssid, password) {
        const pass = String(password ?? "").trim();
        if (!pass || pass === "<hidden>")
            return "WIFI:T:nopass;S:" + root.escapeQr(ssid) + ";;";
        return "WIFI:T:WPA;S:" + root.escapeQr(ssid) + ";P:" + root.escapeQr(pass) + ";;";
    }

    function generateWifiQr(ssid) {
        if (!ssid || wifiPskProc.running || wifiQrProc.running)
            return;
        root.qrSsid = ssid;
        // The "ok" line is printed only if nmcli succeeded; an open network succeeds with an empty password.
        wifiPskProc.command = ["sh", "-c", "out=$(nmcli --show-secrets -g 802-11-wireless-security.psk connection show \"$1\") && printf 'ok\\n%s' \"$out\"", "sh", ssid];
        wifiPskProc.running = true;
    }

    function enableWifi(enabled: bool): void {
        const cmd = enabled ? "on" : "off";
        enableWifiProc.exec(["nmcli", "radio", "wifi", cmd]);
    }

    function toggleWifi(): void {
        const cmd = wifiEnabled ? "off" : "on";
        enableWifiProc.exec(["nmcli", "radio", "wifi", cmd]);
    }

    function rescanWifi(): void {
        rescanProc.running = true;
    }

    function connectToNetwork(ssid: string, password: string): void {
        if (!ssid || ssid.trim().length === 0)
            return;
        const dangerousChars = [";", "`", "$", "|", "&", "\n", "\r", "\\"];
        for (let i = 0; i < dangerousChars.length; i++) {
            if (ssid.includes(dangerousChars[i]))
                return;
        }

        if (password && password.length > 0) {
            connectProc.exec(["nmcli", "dev", "wifi", "connect", ssid, "password", password]);
        } else {
            connectProc.exec(["nmcli", "connection", "up", "id", ssid]);
        }
    }

    function refreshSavedNetworks(): void {
        if (!checkSavedProc.running)
            checkSavedProc.running = true;
    }

    function isNetworkSaved(ssid: string): bool {
        return savedNetworks.includes(ssid);
    }

    // Saved and open networks connect immediately. Secured, unsaved networks
    // return false so the view can ask for a password.
    function connectAuto(ssid: string): bool {
        if (!ssid)
            return false;
        if (isNetworkSaved(ssid)) {
            connectToNetwork(ssid, "");
            return true;
        }
        const network = networks.find(n => n.ssid === ssid);
        if (network && network.isSecure)
            return false;
        connectToNetwork(ssid, "");
        return true;
    }

    // All row decisions live here. Returns false only when the view must ask
    // for a password; the view never inspects AP state itself.
    function connectSelected(ssid: string): bool {
        if (!ssid)
            return false;
        const selected = networks.find(n => n.ssid === ssid);
        if (selected && selected.active) {
            disconnectFromNetwork();
            return true;
        }
        return connectAuto(ssid);
    }

    function disconnectFromNetwork(): void {
        if (active) {
            disconnectProc.exec(["nmcli", "connection", "down", active.ssid]);
        }
    }

    function getWifiStatus(): void {
        wifiStatusProc.running = true;
    }

    Process {
        id: nmMonitor
        command: ["nmcli", "m"]
        stdout: SplitParser {
            onRead: line => {
                root.monitorLine(line);
                getNetworks.running = true;
                savedRefresh.restart();
            }
        }
        onExited: monitorRetry.restart()
    }

    Timer {
        id: savedRefresh
        interval: Config.timing.fastDebounce
        repeat: false
        onTriggered: refreshSavedNetworks()
    }

    Timer {
        id: monitorRetry
        interval: Config.services.polling.networkSaved
        repeat: false
        onTriggered: nmMonitor.running = true
    }

    Process {
        id: wifiStatusProc

        running: true
        command: ["nmcli", "radio", "wifi"]
        environment: ({
                LANG: "C.UTF-8",
                LC_ALL: "C.UTF-8"
            })
        stdout: StdioCollector {
            onStreamFinished: {
                root.wifiEnabled = text.trim() === "enabled";
            }
        }
    }

    Process {
        id: enableWifiProc

        onExited: {
            root.getWifiStatus();
            getNetworks.running = true;
        }
    }

    Process {
        id: rescanProc

        command: ["nmcli", "dev", "wifi", "list", "--rescan", "yes"]
        onExited: {
            getNetworks.running = true;
        }
    }

    Process {
        id: connectProc

        stdout: SplitParser {
            onRead: getNetworks.running = true
        }
        onExited: getNetworks.running = true
    }

    Process {
        id: disconnectProc

        stdout: SplitParser {
            onRead: getNetworks.running = true
        }
    }

    Process {
        id: checkSavedProc

        command: ["nmcli", "-g", "NAME", "connection", "show"]
        environment: ({
                LANG: "C.UTF-8",
                LC_ALL: "C.UTF-8"
            })
        stdout: StdioCollector {
            onStreamFinished: {
                root.savedNetworks = text.trim().split('\n').filter(n => n.length > 0);
            }
        }
    }

    Process {
        id: wifiPskProc

        stdout: StdioCollector {
            onStreamFinished: {
                if (!root.qrOpen)
                    return;
                if (!text.startsWith("ok\n")) {
                    console.warn("Network: could not read the Wi-Fi password, no QR code generated");
                    root.closeWifiQr();
                    return;
                }
                root.wifiQrText = root.buildWifiPayload(root.qrSsid, text.slice(3));
                wifiQrProc.command = ["qrencode", "-t", "PNG", "-s", String(Appearance.ui.bar.networkPanel.qrModuleSize), "-o", Config.paths.wifiQrCacheFile, root.wifiQrText];
                wifiQrProc.running = true;
            }
        }
    }

    Process {
        id: wifiQrProc

        onExited: {
            if (!root.qrOpen)
                return;
            root.wifiQrVersion++;
            root.reloadWifiQrImage();
        }
    }

    Component.onCompleted: {
        nmMonitor.running = true;
        refreshSavedNetworks();
    }

    Timer {
        interval: Config.services.polling.networkSaved
        running: root.pollingActive
        repeat: true
        onTriggered: refreshSavedNetworks()
    }

    Process {
        id: getNetworks

        running: true
        command: ["nmcli", "-g", "ACTIVE,SIGNAL,FREQ,SSID,BSSID,SECURITY", "d", "w"]
        environment: ({
                LANG: "C.UTF-8",
                LC_ALL: "C.UTF-8"
            })
        stdout: StdioCollector {
            onStreamFinished: {
                const PLACEHOLDER = "STRINGWHICHHOPEFULLYWONTBEUSED";
                const rep = new RegExp("\\\\:", "g");
                const rep2 = new RegExp(PLACEHOLDER, "g");

                const allNetworks = text.trim().split("\n").map(n => {
                    const net = n.replace(rep, PLACEHOLDER).split(":");
                    return {
                        active: net[0] === "yes",
                        strength: parseInt(net[1]),
                        frequency: parseInt(net[2]),
                        ssid: net[3]?.replace(rep2, ":") ?? "",
                        bssid: net[4]?.replace(rep2, ":") ?? "",
                        security: net[5] ?? ""
                    };
                }).filter(n => n.ssid && n.ssid.length > 0);

                const networkMap = new Map();
                for (const network of allNetworks) {
                    const existing = networkMap.get(network.ssid);
                    if (!existing) {
                        networkMap.set(network.ssid, network);
                    } else {
                        if (network.active && !existing.active) {
                            networkMap.set(network.ssid, network);
                        } else if (!network.active && !existing.active) {
                            if (network.strength > existing.strength) {
                                networkMap.set(network.ssid, network);
                            }
                        }
                    }
                }

                const networks = Array.from(networkMap.values());

                const rNetworks = root.networks;

                const destroyed = rNetworks.filter(rn => !networks.find(n => n.frequency === rn.frequency && n.ssid === rn.ssid && n.bssid === rn.bssid));
                for (const network of destroyed)
                    rNetworks.splice(rNetworks.indexOf(network), 1).forEach(n => n.destroy());

                for (const network of networks) {
                    const match = rNetworks.find(n => n.frequency === network.frequency && n.ssid === network.ssid && n.bssid === network.bssid);
                    if (match) {
                        match.lastIpcObject = network;
                    } else {
                        rNetworks.push(apComp.createObject(root, {
                            lastIpcObject: network
                        }));
                    }
                }
            }
        }
    }

    component AccessPoint: QtObject {
        required property var lastIpcObject
        readonly property string ssid: lastIpcObject.ssid
        readonly property string bssid: lastIpcObject.bssid
        readonly property int strength: lastIpcObject.strength
        readonly property int frequency: lastIpcObject.frequency
        readonly property bool active: lastIpcObject.active
        readonly property string security: lastIpcObject.security
        readonly property bool isSecure: security.length > 0
        readonly property string signalIcon: root.signalIcon(strength)
    }

    Component {
        id: apComp

        AccessPoint {}
    }
}
