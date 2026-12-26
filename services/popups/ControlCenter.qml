pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

import "../.."

// Visibility is shared through ShellState so omnibox/control-center/powermenu
// are mutually exclusive. Expanded menu state also lives here so closing the
// panel always resets the view.
Singleton {
    id: root

    readonly property bool visible: ServiceShellState.isOpen("controlcenter")

    property bool powerProfileMenuExpanded: false
    property bool audioOutputMenuExpanded: false

    function show() {
        ServiceShellState.show("controlcenter");
    }

    function close() {
        ServiceShellState.close("controlcenter");
        root.closeMenus();
    }

    function toggle() {
        if (root.visible)
            root.close();
        else
            root.show();
    }

    function closeMenus() {
        root.closePowerProfileMenu();
        root.closeAudioOutputMenu();
    }

    function togglePowerProfileMenu() {
        powerProfileMenuExpanded = !powerProfileMenuExpanded;
    }

    function closePowerProfileMenu() {
        powerProfileMenuExpanded = false;
    }

    function toggleAudioOutputMenu() {
        audioOutputMenuExpanded = !audioOutputMenuExpanded;
    }

    function closeAudioOutputMenu() {
        audioOutputMenuExpanded = false;
    }

    IpcHandler {
        target: "controlcenter"

        function toggle() {
            root.toggle();
        }
    }
}
