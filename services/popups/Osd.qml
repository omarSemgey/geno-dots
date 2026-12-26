pragma Singleton

import QtQuick
import Quickshell

import "../.."

// Owns every OSD's show/hide state machine. The seven OSD windows only render
// `Osd.visible("volume")` etc. and never start their own timers.
Singleton {
    id: root

    readonly property var cfg: Config

    // Reassigned (not mutated) so bindings on isVisible() re-evaluate.
    property var _showing: ({})
    property string _topmost: ""

    readonly property bool translatorActive: root._topmost === "translator"

    readonly property var kinds: ["volume", "brightness", "mic", "keyboard", "playerctl", "translator", "screenRecorder"]

    function timeoutFor(kind) {
        const t = root.cfg.osd;
        switch (kind) {
        case "volume":
            return t.volumeTimeoutMs;
        case "brightness":
            return t.brightnessTimeoutMs;
        case "mic":
            return t.micTimeoutMs;
        case "keyboard":
            return t.keyboardTimeoutMs;
        case "playerctl":
            return t.playerctlTimeoutMs;
        case "translator":
            return t.translatorTimeoutMs;
        case "screenRecorder":
            return t.screenRecorderTimeoutMs;
        default:
            return t.defaultTimeoutMs;
        }
    }

    function isShowing(kind) {
        return root._showing[kind] === true;
    }

    // Translator takes priority over every other OSD; the rest yield while it is up.
    function visible(kind) {
        if (!root.isShowing(kind))
            return false;
        if (kind === "translator")
            return true;
        return root._topmost !== "translator";
    }

    function show(kind, ms) {
        if (!kind)
            return;
        const next = Object.assign({}, root._showing);
        next[kind] = true;
        root._showing = next;
        if (kind === "translator")
            root._topmost = "translator";

        const timer = root._timer(kind);
        if (timer) {
            timer.interval = Number(ms) > 0 ? Number(ms) : root.timeoutFor(kind);
            timer.restart();
        }
    }

    function hide(kind) {
        if (!(kind in root._showing))
            return;
        const next = Object.assign({}, root._showing);
        delete next[kind];
        root._showing = next;
        if (kind === "translator" && root._topmost === "translator")
            root._topmost = "";
        const timer = root._timer(kind);
        if (timer)
            timer.stop();
    }

    function hideAll() {
        root._showing = {};
        root._topmost = "";
        for (const kind of root.kinds) {
            const timer = root._timer(kind);
            if (timer)
                timer.stop();
        }
    }

    function _timer(kind) {
        switch (kind) {
        case "volume":
            return volumeTimer;
        case "brightness":
            return brightnessTimer;
        case "mic":
            return micTimer;
        case "keyboard":
            return keyboardTimer;
        case "playerctl":
            return playerctlTimer;
        case "translator":
            return translatorTimer;
        case "screenRecorder":
            return screenRecorderTimer;
        default:
            return null;
        }
    }

    Timer {
        id: volumeTimer
        onTriggered: root.hide("volume")
    }
    Timer {
        id: brightnessTimer
        onTriggered: root.hide("brightness")
    }
    Timer {
        id: micTimer
        onTriggered: root.hide("mic")
    }
    Timer {
        id: keyboardTimer
        onTriggered: root.hide("keyboard")
    }
    Timer {
        id: playerctlTimer
        onTriggered: root.hide("playerctl")
    }
    Timer {
        id: translatorTimer
        onTriggered: root.hide("translator")
    }
    Timer {
        id: screenRecorderTimer
        onTriggered: root.hide("screenRecorder")
    }
}
