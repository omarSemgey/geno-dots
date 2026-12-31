pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import QtQml.WorkerScript

import "../.."

// Single source of truth for keybindings: the file is parsed once by the worker
// at startup, and the same worker owns filtering for the popup.
Singleton {
    id: root

    readonly property var cfg: Config

    readonly property bool visible: ServiceShellState.isOpen("keybinds")
    readonly property string query: ServicePopupController.query("keybinds")
    readonly property int selectedIndex: ServicePopupController.selected("keybinds")
    readonly property int focusToken: ServicePopupController.token("keybinds")

    property var parsedBinds: []
    property int parsedCount: 0
    property int filteredCount: 0

    readonly property alias allBinds: keybindModel
    readonly property alias items: filteredModel
    readonly property bool noResults: filteredCount === 0

    function show() {
        root.reload();
        ServiceShellState.show("keybinds");
        ServicePopupController.reset("keybinds");
        ServicePopupController.requestFocus("keybinds");
    }

    function close() {
        ServiceShellState.close("keybinds");
        ServicePopupController.clamp("keybinds", filteredCount);
    }

    function toggle() {
        if (root.visible)
            root.close();
        else
            root.show();
    }

    function itemAt(index) {
        return index >= 0 && index < filteredModel.count ? filteredModel.get(index) : null;
    }

    function filter() {
        keybindWorker.sendMessage({
            type: "filter",
            query: root.query,
            model: filteredModel
        });
    }

    function activate(key) {
        if (!key)
            return;
        ServiceExternalApps.runShortcut(key);
        root.close();
    }

    function activateSelected() {
        const item = root.itemAt(ServicePopupController.selected("keybinds"));
        if (item)
            root.activate(item.key);
    }

    onQueryChanged: root.filter()

    Connections {
        target: ServiceExternalApps
        function requested(reason) {
            if (reason === "shortcut")
                root.close();
        }
    }

    ListModel {
        id: keybindModel
    }

    ListModel {
        id: filteredModel
    }

    WorkerScript {
        id: keybindWorker

        source: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/quickshell/workers/keybindWorker.js"

        onMessage: message => {
            if (message.type === "parsed") {
                root.parsedBinds = message.binds ?? [];
                root.parsedCount = message.count ?? 0;
                root.filter();
            } else if (message.type === "filtered") {
                root.filteredCount = message.count ?? 0;
                ServicePopupController.clamp("keybinds", root.filteredCount);
            }
        }
    }

    // The configured path arrives after startup, so read again whenever it changes.
    readonly property string configPath: root.cfg.paths.keybindsConfig
    onConfigPathChanged: root.reload()

    function reload() {
        reader.exec(["cat", root.configPath]);
    }

    Process {
        id: reader

        onExited: code => {
            if (code !== 0)
                console.warn(`Keybinds: could not read ${root.configPath}`);
        }

        stdout: StdioCollector {
            onStreamFinished: keybindWorker.sendMessage({
                type: "parse",
                data: text,
                model: keybindModel
            })
        }
    }

    Component.onCompleted: root.reload()

    IpcHandler {
        target: "keybinds"

        function toggle() {
            root.toggle();
        }
    }
}
