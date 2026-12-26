pragma Singleton

import Quickshell

import "../.."

// Cross-window coordination. Exactly one of these panels is open at a time.
// This used to be implemented by views reaching into each other's windows.
Singleton {
    id: root

    readonly property var cfg: Config

    property string activePanel: ""

    function isOpen(name) {
        return root.activePanel === name;
    }

    function show(name) {
        root.activePanel = name;
    }

    function close(name) {
        if (root.activePanel === name)
            root.activePanel = "";
    }

    function toggle(name) {
        root.activePanel = root.activePanel === name ? "" : name;
    }

    function closeAll() {
        root.activePanel = "";
    }
}
