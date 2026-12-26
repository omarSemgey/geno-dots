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
                    const keyboard = (data.keyboards ?? []).find(k => k.active_keymap);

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
            if (event.name === "activelayout")
                root.refresh();
        }
    }

    Component.onCompleted: root.refresh()
}
