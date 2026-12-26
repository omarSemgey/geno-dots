pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.SystemTray as Tray

// Owns tray item access, activation, menus and icon-path normalization.
Singleton {
    id: root

    readonly property var items: Tray.SystemTray.items
    readonly property int count: Tray.SystemTray.items.values.length
    readonly property bool hasItems: count > 0

    function iconUrl(icon) {
        if (typeof icon === "string" && icon.includes("?path=")) {
            const parts = icon.split("?path=");
            const name = parts[0];
            const base = parts[1] ?? "";
            const fileName = name.slice(name.lastIndexOf("/") + 1);
            return Qt.resolvedUrl(`${base}/${fileName}`);
        }
        return icon;
    }

    function activate(item) {
        if (item)
            item.activate();
    }

    function showMenu(item, window, x, y) {
        if (item && item.hasMenu && window)
            item.display(window, x, y);
    }
}
