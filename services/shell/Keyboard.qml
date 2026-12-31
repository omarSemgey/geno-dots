pragma Singleton
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import QtQuick
import "../.."

Singleton {
    id: root

    property string layout: "English (US)"
    readonly property string shortLabel: layout.includes("Arabic") ? "Ar" : "En"

    function refresh() {
        if (!readLayout.running)
            readLayout.running = true;
    }

    function switchLayout() {
        ServiceExternalApps.switchKeyboardLayout();
    }

    Process {
        id: readLayout
        command: ["hyprctl", "devices", "-j"]

        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse(text);
                    // Many devices report as keyboards; only the main one follows layout switches reliably.
                    const list = data.keyboards ?? [];
                    const keyboard = list.find(k => k.main && k.active_keymap) ?? list.find(k => k.active_keymap);

                    if (keyboard)
                        root.layout = keyboard.active_keymap;
                } catch (e) {
                    console.warn("Keyboard layout detection failed:", e);
                }
            }
        }
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            // The event is "keyboard name,layout name", so it already says which layout is now active.
            if (event.name !== "activelayout")
                return;
            const layout = event.data.slice(event.data.lastIndexOf(",") + 1);
            if (layout && layout !== "error")
                root.layout = layout;
        }
    }

    Component.onCompleted: root.refresh()
}
