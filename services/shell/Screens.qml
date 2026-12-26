pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

// Single source of truth for "which screen is this window on".
// Every popup/OSD used to repeat the same focused-monitor expression.
Singleton {
    id: root

    readonly property var focusedScreen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]

    property string cursorScreenName: ""
    property bool cursorKnown: false

    function screenNamed(name) {
        return Quickshell.screens.find(s => s.name === name) ?? root.focusedScreen;
    }

    // Same helper with an explicit fallback, for windows that keep their own target.
    function pick(name) {
        return root.screenNamed(name);
    }

    function screenUnderCursor() {
        return root.cursorKnown ? root.screenNamed(root.cursorScreenName) : root.focusedScreen;
    }

    // Player windows open away from the mouse. With two monitors this is the
    // other one; with one monitor it falls back to the current screen.
    function otherScreenName() {
        const screens = Quickshell.screens;
        const cursor = root.screenUnderCursor();
        if (!screens || screens.length < 2 || !cursor)
            return cursor?.name ?? "";
        return (screens.find(s => s.name !== cursor.name) ?? cursor).name ?? "";
    }

    function moveCursorToScreen(name: string): void {
        const screen = root.screenNamed(name);
        if (!screen)
            return;
        const monitor = Hyprland.monitors.values.find(m => m.name === screen.name);
        const x = Math.round((monitor?.x ?? screen.x) + (monitor?.width ?? screen.width) / 2);
        const y = Math.round((monitor?.y ?? screen.y) + (monitor?.height ?? screen.height) / 2);
        Hyprland.dispatch("hl.dsp.cursor.move({x=" + x + ", y=" + y + "})");
    }

    // Hyprland emits focusedmon when the active monitor changes (including
    // mouse-driven focus). This keeps the mouse monitor current without polling.
    function refreshCursorScreen() {
        if (!cursorProc.running)
            cursorProc.running = true;
    }

    Component.onCompleted: {
        const focusedName = Hyprland.focusedMonitor?.name ?? "";
        if (focusedName !== "") {
            root.cursorScreenName = focusedName;
            root.cursorKnown = true;
        }
        root.refreshCursorScreen();
    }

    Connections {
        target: Hyprland

        function onRawEvent(event) {
            if (event.name === "focusedmon" || event.name === "focusedmonv2") {
                const parts = event.parse(2);
                if (parts.length > 0 && parts[0]) {
                    root.cursorScreenName = String(parts[0]);
                    root.cursorKnown = true;
                }
            } else if (event.name === "monitoradded" || event.name === "monitoraddedv2" || event.name === "monitorremoved" || event.name === "monitorremovedv2") {
                root.refreshCursorScreen();
            }
        }
    }

    // Fallback for the initial cursor query and monitor hotplug.
    Process {
        id: cursorProc

        command: ["sh", "-c", "hyprctl cursorpos -j; printf '\\n---\\n'; hyprctl monitors -j"]

        stdout: StdioCollector {
            onStreamFinished: {
                const parts = text.split("---");
                if (parts.length < 2) {
                    root.cursorKnown = false;
                    return;
                }
                let cursor;
                let monitors;
                try {
                    cursor = JSON.parse(parts[0]);
                    monitors = JSON.parse(parts[1]);
                } catch (error) {
                    root.cursorKnown = false;
                    return;
                }
                const match = monitors.find(monitor => cursor.x >= monitor.x && cursor.x < monitor.x + monitor.width && cursor.y >= monitor.y && cursor.y < monitor.y + monitor.height);
                root.cursorScreenName = match?.name ?? "";
                root.cursorKnown = match !== undefined;
            }
        }
    }
}
