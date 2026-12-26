pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.UPower

import "../.."

// Single source of truth for battery state and the plug-in expand policy.
// The bar battery item only renders these values.
Singleton {
    id: root

    readonly property var cfg: Config
    readonly property var device: UPower.displayDevice

    readonly property real percentage: device?.percentage ?? 0
    readonly property int batteryLevel: Math.round(percentage * 100)

    readonly property bool isCharging: device?.state === UPowerDeviceState.Charging
    readonly property bool isFullyCharged: device?.state === UPowerDeviceState.FullyCharged
    readonly property bool isPluggedIn: isCharging || isFullyCharged

    readonly property int warningThreshold: 25
    readonly property int lowThreshold: 15
    readonly property int fullThreshold: 95
    readonly property int mediumThreshold: 60
    readonly property int brightThreshold: 50

    readonly property bool isWarning: batteryLevel <= warningThreshold && batteryLevel > lowThreshold
    readonly property bool isLow: batteryLevel <= lowThreshold
    readonly property bool isCritical: isLow && !isPluggedIn
    readonly property bool hidePercentage: isPluggedIn && isFullyCharged

    property bool wasPluggedIn: false
    property bool showExpandedMode: false
    property bool justPluggedIn: false

    signal pluggedIn

    onIsPluggedInChanged: {
        if (isPluggedIn && !wasPluggedIn) {
            justPluggedIn = true;
            showExpandedMode = true;
            root.pluggedIn();
            expandTimer.restart();
        }
        wasPluggedIn = isPluggedIn;
    }

    Timer {
        id: expandTimer
        interval: root.cfg.bar.battery.expandTimeoutMs
        onTriggered: {
            root.showExpandedMode = false;
            root.justPluggedIn = false;
        }
    }
}
