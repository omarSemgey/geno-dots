pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import "../.."

// Owns the picker's selection and apply actions. The view only renders this
// state and forwards key presses; no searching or command building happens
// while the picker opens.
Singleton {
    id: root

    property bool visible: false
    readonly property var targetScreen: ServiceScreens.focusedScreen

    readonly property int selected: ServicePopupController.selected("wallpaper")
    readonly property string query: ServiceWallpapers.query
    readonly property var currentItem: ServiceWallpapers.itemAt(root.selected)
    readonly property string currentPath: root.currentItem ? root.currentItem.path : ""

    // Set while a deletion is in flight so the model refresh keeps the cursor
    // on the wallpaper that takes the removed one's place.
    property int pendingDeleteIndex: -1

    property int variant: 0
    property int hoverVariant: -1
    property bool optionsFocus: false

    readonly property int previewIndex: hoverVariant >= 0 ? hoverVariant : variant
    readonly property var previewColors: ServiceWallpaperPalette.resolvedColors(root.currentPath, root.previewIndex)
    readonly property var variants: ServiceWallpaperPalette.variants(root.currentPath)
    readonly property bool shellPreview: optionsFocus || hoverVariant >= 0

    function toggle() {
        if (root.visible)
            root.close();
        else
            root.show();
    }
    function show() {
        // Set the selection before showing: the backdrop starts loading the
        // focused wallpaper on `active`, not the one left over from last time.
        ServicePopupController.reset("wallpaper");
        root.visible = true;
        root.variant = 0;
        root.hoverVariant = -1;
        root.optionsFocus = false;
        ServiceWallpaperPalette.schedulePrefetch();
    }
    function close() {
        root.visible = false;
        root.variant = 0;
        root.hoverVariant = -1;
        root.optionsFocus = false;
    }

    function setQuery(text) {
        ServiceWallpapers.setQuery(text);
    }
    function isAvailable(index) {
        const item = ServiceWallpapers.itemAt(index);
        return !!item && !ServiceWallpaperThumbs.isFailed(item.path);
    }

    // Walk outward from the requested index so a broken wallpaper never becomes
    // the selection. The item list itself is never reindexed.
    function nearestAvailable(index, direction) {
        const count = ServiceWallpapers.count;
        if (count === 0)
            return -1;
        const start = Math.max(0, Math.min(count - 1, index));
        if (root.isAvailable(start))
            return start;
        for (let step = 1; step < count; step++) {
            const forward = start + step < count ? start + step : -1;
            const backward = start - step >= 0 ? start - step : -1;
            const candidates = direction > 0 ? [forward, backward] : [backward, forward];
            for (const candidate of candidates)
                if (candidate >= 0 && root.isAvailable(candidate))
                    return candidate;
        }
        return -1;
    }

    function select(index) {
        const target = root.nearestAvailable(index, index >= root.selected ? 1 : -1);
        if (target < 0)
            return;
        ServicePopupController.setSelected("wallpaper", target);
        root.variant = 0;
        root.hoverVariant = -1;
        root.optionsFocus = false;
        ServiceWallpaperPalette.schedulePrefetch();
    }
    function move(delta) {
        if (delta === 0)
            return;
        let next = root.selected;
        for (let i = 0; i < ServiceWallpapers.count; i++) {
            next += Math.sign(delta);
            if (next < 0 || next >= ServiceWallpapers.count)
                return;
            if (root.isAvailable(next)) {
                root.select(next);
                return;
            }
        }
    }
    function moveVariant(delta) {
        if (root.variants.length < 2)
            return;
        let pos = 0;
        for (let i = 0; i < root.variants.length; i++)
            if (root.variants[i].index === root.variant)
                pos = i;
        pos = Math.max(0, Math.min(root.variants.length - 1, pos + delta));
        root.variant = root.variants[pos].index;
        ServiceWallpaperPalette.schedulePrefetch();
    }
    function setOptionsFocus(value) {
        root.optionsFocus = value === true;
        ServiceWallpaperPalette.schedulePrefetch();
    }
    function setHoverVariant(index) {
        root.hoverVariant = index;
        ServiceWallpaperPalette.schedulePrefetch();
    }
    function setVariant(index) {
        root.variant = index;
        ServiceWallpaperPalette.schedulePrefetch();
    }

    function apply(path, index) {
        if (!path || path.length === 0)
            return;
        ServiceExternalApps.applyWallpaper(path, index);
        root.close();
    }
    function applyCurrent() {
        if (ServiceWallpaperThumbs.isFailed(root.currentPath))
            return;
        root.apply(root.currentPath, root.variant);
    }

    // Deletes the selected wallpaper itself, plus its generated preview files.
    function deleteCurrent() {
        const item = root.currentItem;
        if (!item || !item.path || item.path.split("/").includes(".."))
            return;
        root.pendingDeleteIndex = root.selected;
        root.variant = 0;
        root.hoverVariant = -1;
        root.optionsFocus = false;
        ServiceWallpaperThumbs.clearFailed(item.path);

        const cache = ServiceWallpaperThumbs.cacheDir;
        const args = ["rm", "-f", "--", item.path];
        for (let i = 0; i < 4; i++)
            args.push(cache + "/palettes/" + item.name + "." + i + ".json");
        args.push(cache + "/thumbs-hq/" + item.name + ".jpg");
        deleteProcess.exec(args);
    }

    Process {
        id: deleteProcess

        onExited: function (exitCode) {
            if (exitCode === 0)
                ServiceWallpaperThumbs.build();
            else
                root.pendingDeleteIndex = -1;
        }
    }

    Connections {
        target: ServiceWallpapers
        function onItemsChanged() {
            if (ServiceWallpapers.count === 0)
                return;
            if (root.pendingDeleteIndex >= 0) {
                const index = Math.min(root.pendingDeleteIndex, Math.max(0, ServiceWallpapers.count - 1));
                root.pendingDeleteIndex = -1;
                root.select(index);
            } else
                root.select(0);
        }
    }

    IpcHandler {
        target: "wallpaperSelector"

        function toggle(): void {
            root.toggle();
        }
    }
}
