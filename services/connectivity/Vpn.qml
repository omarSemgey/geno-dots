pragma Singleton

import QtQuick 6.10
import Quickshell
import Quickshell.Io
import "../.."

Singleton {
    id: root

    property bool vpnOn: false
    property string vpnName: ""
    property bool pendingRefresh: false

    Component.onCompleted: {
        monitor.running = true;
        refresh();
    }

    function refresh() {
        if (statusProc.running) {
            pendingRefresh = true;
            return;
        }
        statusProc.running = true;
    }

    function toggle() {
        if (vpnOn)
            stop();
        else
            start();
    }

    function start() {
        if (vpnOn || vpnName === "")
            return;
        nmcliProc.exec(["nmcli", "connection", "up", vpnName]);
    }

    function stop() {
        if (!vpnOn || vpnName === "")
            return;
        nmcliProc.exec(["nmcli", "connection", "down", vpnName]);
    }

    // NetworkManager events are the primary state source. This gives immediate
    // updates for nmtui/nmcli toggles instead of waiting for a poll.
    Process {
        id: monitor

        command: ["nmcli", "m"]
        stdout: SplitParser {
            onRead: root.refresh()
        }
        onExited: monitorRetry.restart()
    }

    Timer {
        id: monitorRetry
        interval: Config.services.polling.vpn
        repeat: false
        onTriggered: monitor.running = true
    }

    // One query covers both the available profile and its active state. STATE
    // is empty for inactive connections and "activated" for active ones.
    Process {
        id: statusProc

        command: ["nmcli", "-t", "-f", "TYPE,NAME,STATE", "connection", "show"]

        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n");
                let foundProfile = "";
                let activeProfile = "";

                for (let i = 0; i < lines.length; i++) {
                    const parts = lines[i].split(":");
                    if (parts.length < 3)
                        continue;
                    const type = parts[0].trim();
                    if (type !== "vpn" && type !== "wireguard")
                        continue;
                    const state = parts[parts.length - 1].trim();
                    const name = parts.slice(1, -1).join(":").trim();
                    if (name === "")
                        continue;
                    if (foundProfile === "")
                        foundProfile = name;

                    if (state === "activated") {
                        activeProfile = name;
                        break;
                    }
                }

                root.vpnName = activeProfile !== "" ? activeProfile : foundProfile;
                root.vpnOn = activeProfile !== "";

                if (root.pendingRefresh) {
                    root.pendingRefresh = false;
                    root.refresh();
                }
            }
        }

        stderr: StdioCollector {}
    }

    Process {
        id: nmcliProc

        onExited: root.refresh()

        stderr: StdioCollector {
            onStreamFinished: {
                if (text.trim().length > 0)
                    console.warn("VPN command failed:", text.trim());
            }
        }
    }

    Timer {
        interval: Config.services.polling.vpn
        repeat: true
        running: true
        onTriggered: root.refresh()
    }
}
