pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick
import "../.."

Singleton {
    id: root

    property bool active: true

    property real cpuPerc: 0
    property real lastCpuIdle: 0
    property real lastCpuTotal: 0

    property real memUsedGB: 0
    property real memTotalGB: 0

    readonly property real memPerc: memTotalGB > 0 ? memUsedGB / memTotalGB : 0
    readonly property string cpuLabel: Math.round(cpuPerc * 100) + "%"
    readonly property string memLabel: Math.round(memPerc * 100) + "%"
    readonly property string memGbLabel: (Math.round(memUsedGB * 10) / 10) + " GB"
    readonly property string gpuLabel: Math.round(gpuPerc * 100) + "%"
    readonly property string tempLabel: Math.round(Math.max(cpuTemp, gpuTemp)) + "°"
    readonly property string usageLabel: cpuLabel + " / " + gpuLabel
    readonly property string tempDetailLabel: Math.round(cpuTemp) + "° / " + Math.round(gpuTemp) + "°"

    readonly property real usageValue: Math.max(cpuPerc, gpuPerc) * 100
    readonly property real memValue: memPerc * 100
    readonly property real tempValue: Math.max(cpuTemp, gpuTemp)

    readonly property bool cpuAlert: cpuPerc > 0.9
    readonly property bool memAlert: memPerc > 0.9
    readonly property bool tempAlert: tempValue > 85
    readonly property bool tempWarm: tempValue > 70

    property real cpuTemp: 0
    property real gpuTemp: 0
    property real gpuPerc: 0
    property real gpuMemUsed: 0
    property real gpuMemTotal: 0
    property real gpuPower: 0

    property bool hasGpu: false
    property string gpuType: "none"

    Component.onCompleted: {
        detectGpu();
    }

    function updateStats() {
        if (!sysStatsProcess.running)
            sysStatsProcess.running = true;
    }

    function updateTemps() {
        if (!cpuTempProc.running)
            cpuTempProc.running = true;

        if (gpuType === "nvidia" && !gpuStatsProc.running)
            gpuStatsProc.running = true;
    }

    function detectGpu() {
        gpuDetectProc.running = true;
    }

    Process {
        id: sysStatsProcess
        command: ["/bin/sh", "-c", "cat /proc/stat | grep '^cpu ' && free -b | grep Mem"]
        running: false

        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n");

                if (lines.length >= 1) {
                    const cpuParts = lines[0].split(/\s+/);

                    if (cpuParts.length >= 5) {
                        const user = parseInt(cpuParts[1]);
                        const nice = parseInt(cpuParts[2]);
                        const system = parseInt(cpuParts[3]);
                        const idle = parseInt(cpuParts[4]);

                        const total = user + nice + system + idle;

                        if (root.lastCpuTotal > 0) {
                            const totalDiff = total - root.lastCpuTotal;
                            const idleDiff = idle - root.lastCpuIdle;

                            if (totalDiff > 0)
                                root.cpuPerc = 1 - (idleDiff / totalDiff);
                        }

                        root.lastCpuIdle = idle;
                        root.lastCpuTotal = total;
                    }
                }

                if (lines.length >= 2) {
                    const memParts = lines[1].split(/\s+/);

                    if (memParts.length >= 3) {
                        root.memTotalGB = parseInt(memParts[1]) / (1024 ** 3);
                        root.memUsedGB = parseInt(memParts[2]) / (1024 ** 3);
                    }
                }
            }
        }
    }

    Process {
        id: gpuDetectProc
        command: ["/bin/sh", "-c", "if command -v nvidia-smi >/dev/null 2>&1; then echo nvidia; else echo none; fi"]
        running: false

        stdout: SplitParser {
            onRead: data => {
                const type = data.trim();

                root.gpuType = type;
                root.hasGpu = type !== "none";

                if (type === "nvidia")
                    root.updateTemps();
            }
        }
    }

    Process {
        id: cpuTempProc
        command: ["/bin/sh", "-c", "sensors | grep 'Package id 0' | awk '{print $4}' | tr -d '+°C'"]
        running: false

        stdout: SplitParser {
            onRead: data => {
                root.cpuTemp = parseFloat(data.trim()) || 0;
            }
        }
    }

    Process {
        id: gpuStatsProc
        command: ["/bin/sh", "-c", "nvidia-smi --query-gpu=temperature.gpu,utilization.gpu,memory.used,memory.total,power.draw --format=csv,noheader,nounits"]
        running: false

        stdout: SplitParser {
            onRead: data => {
                const values = data.trim().split(",").map(v => parseFloat(v.trim()));
                if (values.length >= 5) {
                    root.gpuTemp = values[0] || 0;
                    root.gpuPerc = (values[1] || 0) / 100;
                    root.gpuMemUsed = values[2] || 0;
                    root.gpuMemTotal = values[3] || 0;
                    root.gpuPower = values[4] || 0;
                }
            }
        }
    }

    Timer {
        id: updateTimer
        interval: ServiceControlCenter.visible ? Config.services.polling.systemUsageOpen : Config.services.polling.systemUsage
        repeat: true
        running: root.active
        triggeredOnStart: true

        onTriggered: {
            updateStats();
            updateTemps();
        }
    }

    Connections {
        target: ServiceControlCenter

        function onVisibleChanged() {
            updateTimer.restart();
        }
    }
}
