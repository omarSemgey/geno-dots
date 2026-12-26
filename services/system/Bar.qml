pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

import "../.."

// Owns the bar's visibility and the whole popup state machine. Views only
// render the current state; they never duplicate the close/hover/anchor logic.
Singleton {
    id: root

    readonly property var cfg: Config
    readonly property var pcfg: cfg.bar.popup

    property bool visible: true

    property string activePopup: ""
    readonly property bool hasPopup: activePopup !== ""
    property bool popupClosing: false
    property int popupGeneration: 0

    readonly property bool keyboardFocus: root.hasPopup && !root.popupClosing

    // Connectivity panels stay open until an explicit close (icon, outside
    // click or Escape). Hovering out must not dismiss them.
    readonly property bool keepOpenOnMouseExit: activePopup === "network" || activePopup === "bluetooth" || activePopup === "kdeconnect"

    // Hover policy for the auto-close timer.
    property bool mouseHasEntered: false
    property bool mouseInside: false

    function toggle() {
        visible = !visible;
    }

    function togglePopup(name: string) {
        if (!name)
            return;
        if (activePopup === name) {
            closePopup();
            return;
        }
        popupGeneration++;
        popupClosing = false;
        mouseHasEntered = false;
        mouseInside = false;
        closeTimer.stop();
        activePopup = name;
    }

    function closePopup() {
        if (!root.hasPopup && !root.popupClosing)
            return;
        popupGeneration++;
        popupClosing = true;
        closeTimer.stop();
    }

    // Called by the view once the close animation has finished.
    function finishClose() {
        activePopup = "";
        popupClosing = false;
        mouseHasEntered = false;
        mouseInside = false;
    }

    // Views map this name to their local anchor item.
    function popupAnchorTarget(name: string): string {
        if (name === "network" || name === "bluetooth" || name === "kdeconnect")
            return "connectivity";
        if (name === "battery")
            return "power";
        return "right";
    }

    function setMouseInside(inside: bool) {
        mouseInside = inside;
        if (inside) {
            mouseHasEntered = true;
            closeTimer.stop();
        } else if (mouseHasEntered && root.hasPopup && !root.keepOpenOnMouseExit) {
            closeTimer.restart();
        }
    }

    Timer {
        id: closeTimer
        interval: root.pcfg.closeTimerInterval
        onTriggered: {
            if (!root.mouseInside && root.mouseHasEntered && root.hasPopup && !root.keepOpenOnMouseExit)
                root.closePopup();
        }
    }

    IpcHandler {
        target: "bar"

        function toggle() {
            root.toggle();
        }
    }
}
