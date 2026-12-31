pragma Singleton

import QtQuick
import Quickshell

import "../.."

Singleton {
    id: root

    SystemClock {
        id: clock
        precision: SystemClock.Seconds
    }

    property alias enabled: clock.enabled

    // Shared colon blink: clocks read this instead of owning duplicate timers.
    property bool colonVisible: true

    Timer {
        interval: Config.bar.clock.colonBlinkInterval
        running: true
        repeat: true
        onTriggered: root.colonVisible = !root.colonVisible
    }

    // SystemClock.date can be undefined or invalid until its first tick. Every
    // consumer goes through this helper so Qt never sees an unusable date.
    function currentDate() {
        const d = clock.date;
        if (d && typeof d.getFullYear === "function" && Number.isFinite(d.getTime()))
            return d;
        return new Date();
    }

    function format(fmt: string): string {
        const when = root.currentDate();
        if (fmt !== "h")
            return Qt.formatDateTime(when, fmt);
        let fullTime = Qt.formatDateTime(when, "h AP");
        let hourOnly = fullTime.split(" ")[0];
        return hourOnly;
    }
}
