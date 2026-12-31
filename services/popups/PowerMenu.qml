pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

import "../.."

// Owns the power options, their commands, the target screen and the IPC API.
// The view only renders `options` and forwards selection/activation.
Singleton {
    id: root

    readonly property var cfg: Config

    readonly property bool visible: ServiceShellState.isOpen("powermenu")
    readonly property int selectedIndex: ServicePopupController.selected("powermenu")

    property var targetScreen: ServiceScreens.focusedScreen

    readonly property var options: [
        {
            id: "suspend",
            icon: "󰤄",
            label: "Sleep",
            hint: "Suspend"
        },
        {
            id: "poweroff",
            icon: "󰐥",
            label: "Shutdown",
            hint: "Power off"
        },
        {
            id: "reboot",
            icon: "󰜉",
            label: "Reboot",
            hint: "Restart"
        }
    ]

    function show() {
        root.targetScreen = ServiceScreens.focusedScreen;
        ServiceShellState.show("powermenu");
        ServicePopupController.reset("powermenu");
        ServicePopupController.requestFocus("powermenu");
    }

    function close() {
        ServiceShellState.close("powermenu");
    }

    function toggle() {
        if (root.visible)
            root.close();
        else
            root.show();
    }

    function runCommand(command) {
        root.close();
        if (!command || command.length === 0)
            return;
        runner.exec(command);
    }

    function suspend() {
        root.runCommand(root.cfg.powermenu.suspendCommand);
    }
    function poweroff() {
        root.runCommand(root.cfg.powermenu.poweroffCommand);
    }
    function reboot() {
        root.runCommand(root.cfg.powermenu.rebootCommand);
    }

    function activate(index) {
        const option = root.options[index];
        if (!option)
            return;
        switch (option.id) {
        case "suspend":
            root.suspend();
            break;
        case "poweroff":
            root.poweroff();
            break;
        case "reboot":
            root.reboot();
            break;
        }
    }

    onVisibleChanged: if (visible)
        root.targetScreen = ServiceScreens.focusedScreen

    Process {
        id: runner
    }

    IpcHandler {
        target: "powermenu"

        function toggle() {
            root.toggle();
        }
        function open() {
            root.show();
        }
        function close() {
            root.close();
        }
    }
}
