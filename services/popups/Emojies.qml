pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

import "../../assets/emojies/emojies.js" as EmojiData
import "../.."

// Owns the static emoji list, recents, filtering and clipboard actions.
// The emoji data is pre-parsed into EmojiData, so startup never reads or
// transforms the source database.
Singleton {
    id: root

    readonly property var cfg: Config

    readonly property bool visible: ServiceShellState.isOpen("emojies")
    readonly property string query: ServicePopupController.query("emojies")
    readonly property int selectedIndex: ServicePopupController.selected("emojies")
    readonly property int focusToken: ServicePopupController.token("emojies")

    property var recent: []
    property var searchEntries: []
    property var items: []
    property int filteredCount: 0
    readonly property bool noResults: filteredCount === 0

    function show() {
        ServiceShellState.show("emojies");
        ServicePopupController.setQuery("emojies", "");
        ServicePopupController.setSelected("emojies", 0);
        ServicePopupController.requestFocus("emojies");
    }

    function close() {
        ServiceShellState.close("emojies");
        ServicePopupController.clamp("emojies", filteredCount);
    }

    function toggle() {
        if (root.visible)
            root.close();
        else
            root.show();
    }

    function itemAt(index) {
        return index >= 0 && index < root.items.length ? root.items[index] : null;
    }

    function makeEntry(item) {
        return {
            emoji: item?.emoji ?? "",
            keywords: item?.keywords ?? "",
            lower: String(item?.keywords ?? "").toLowerCase()
        };
    }

    function matches(item, query) {
        return !query || (item?.lower ?? String(item?.keywords ?? "").toLowerCase()).includes(query);
    }

    function applyFilter(text) {
        const needle = String(text ?? "").trim().toLowerCase();
        let result;

        if (needle === "") {
            // Keep the full list warm without allocating ~1900 objects again.
            result = root.recent.concat(root.searchEntries);
        } else {
            result = [];
            for (const item of root.recent) {
                if (root.matches(item, needle))
                    result.push(item);
            }
            for (const item of root.searchEntries) {
                if (root.matches(item, needle))
                    result.push(item);
            }
        }

        // Replacing the array is atomic for ListView. Mutating a shared
        // ListModel from a worker while delegates are being created is what
        // made rapid searches crash Qt.
        root.items = result;
        root.filteredCount = result.length;
        ServicePopupController.clamp("emojies", result.length);
    }

    function filter() {
        filterTimer.restart();
    }

    function saveRecent(item) {
        if (!item)
            return;
        const list = [root.makeEntry(item)];
        for (const old of root.recent) {
            if (old.emoji !== item.emoji)
                list.push(root.makeEntry(old));
        }
        const trimmed = list.slice(0, root.cfg.emojies.maxRecent);
        root.recent = trimmed;

        let content = "";
        for (const entry of trimmed)
            content += entry.emoji + " " + entry.keywords + "\n";
        recentWriter.setText(content);
        root.applyFilter(root.query);
    }

    function copyItem(item) {
        if (!item)
            return;
        const glyph = ServiceExternalApps.shellQuote(item.emoji);
        // Close immediately so the popup doesn't feel laggy; copy runs in background.
        root.close();
        Quickshell.execDetached(["sh", "-c", `printf '%s' ${glyph} | wl-copy`]);
        Qt.callLater(() => root.saveRecent(item));
    }

    function copySelected() {
        root.copyItem(root.itemAt(ServicePopupController.selected("emojies")));
    }

    Component.onCompleted: {
        const prepared = [];
        for (const item of EmojiData.emojis)
            prepared.push(root.makeEntry(item));
        root.searchEntries = prepared;
        root.applyFilter(root.query);
    }

    onQueryChanged: root.filter()

    Timer {
        id: filterTimer

        interval: ComponentMaterial3Anim.duration.fast
        repeat: false
        onTriggered: root.applyFilter(root.query)
    }

    Connections {
        target: ServiceExternalApps
        function requested(reason) {
            if (reason === "emoji")
                root.close();
        }
    }

    FileView {
        id: recentFile

        path: `${(Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config")}/quickshell/assets/emojies/emojies.recent`

        onLoaded: {
            const items = [];
            for (const line of text().split("\n")) {
                const parts = line.trim().split(/\s+/);
                if (parts.length < 2)
                    continue;
                const emoji = parts.shift();
                items.push(root.makeEntry({
                    emoji: emoji,
                    keywords: parts.join(" ")
                }));
            }
            root.recent = items.slice(0, root.cfg.emojies.maxRecent);
            root.applyFilter(root.query);
        }
    }

    FileView {
        id: recentWriter

        path: `${(Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config")}/quickshell/assets/emojies/emojies.recent`
        preload: false
    }

    IpcHandler {
        target: "emojies"

        function toggle() {
            root.toggle();
        }
    }
}
