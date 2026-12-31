pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import "../.."

// Fullscreen wallpaper selector on the focused monitor.  qs ipc call wallpaperSelector toggle
PanelWindow {
    id: root

    readonly property bool shouldShow: ServiceWallpaperSelector.visible

    screen: ServiceWallpaperSelector.targetScreen
    visible: ServiceWallpaperSelector.visible
    color: Appearance.palette.background
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "wallpaper-selector"
    WlrLayershell.keyboardFocus: shouldShow ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    ModuleWallpaperSelectorView {
        id: view
        anchors.fill: parent
        shown: root.shouldShow

        onCloseRequested: ServiceWallpaperSelector.close()
    }
}
