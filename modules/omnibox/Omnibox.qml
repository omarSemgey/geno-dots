import QtQuick 6.10
import Quickshell
import Quickshell.Wayland

import "../.."

// Thin window: data, ranking, history and activation live in ServiceOmnibox.
//
// The window never resizes, moves or re-anchors while it is open: a layer-shell
// resize or an anchor flip makes the compositor reposition the surface, and that
// is what made the growth and the mode changes look broken. It always spans the
// free height under the bar, anchored the same way in every mode, and the card
// inside it does the moving. It appears the way the clipboard and emoji popups
// do (no entry animation of its own), and the input mask follows the card.
PanelWindow {
    id: root

    property var colors: ServiceColors
    screen: ServiceScreens.focusedScreen

    readonly property bool shouldShow: ServiceOmnibox.visible
    readonly property var visibleEntries: ServiceOmnibox.visibleEntries

    readonly property var cfg: Config
    readonly property var lcfg: cfg.omnibox

    // The window spans the whole free area under the bar (no top margin), so its own
    // height is the free height. Keybinds has no anchors, which makes the compositor center
    // it in that same area; this is the same centering done by hand, so the apps card
    // starts on exactly the same top edge as Keybinds, the clipboard, emoji and mixer popups.
    readonly property real pinnedY: Math.max(0, Math.round((root.height - cfg.keybinds.height) / 2))

    // Where the middle of the free area is, in this window's own coordinates.
    readonly property real centerY: root.height / 2

    // 0 = pinned on the Keybinds line (apps), 1 = centered (every other mode). Animated, so
    // cycling modes with Tab glides the card instead of teleporting it.
    property real compactBlend: 0

    Behavior on compactBlend {
        id: blendBehavior

        NumberAnimation {
            duration: ComponentMaterial3Anim.presets.standard.duration
            easing.type: ComponentMaterial3Anim.presets.standard.easing
        }
    }

    function syncLayout(animated) {
        blendBehavior.enabled = animated;
        root.compactBlend = ServiceOmnibox.layoutCompact ? 1 : 0;
    }

    onShouldShowChanged: if (shouldShow)
        root.syncLayout(false)

    Connections {
        target: ServiceOmnibox

        function onLayoutCompactChanged() {
            root.syncLayout(root.shouldShow);
        }
    }

    function closeOmnibox() {
        ServiceOmnibox.close();
    }

    onVisibleEntriesChanged: ServicePopupController.clamp("omnibox", root.visibleEntries.length)

    implicitWidth: lcfg.width
    implicitHeight: lcfg.height

    anchors {
        top: true
        bottom: true
        left: true
    }

    margins {
        left: Math.max(0, Math.round((screen.width - root.implicitWidth) / 2))
    }

    // This window is anchored to three edges, so the default "auto" exclusion would reserve
    // its whole width as an exclusive zone on the left and Hyprland would shrink the tiled
    // windows to make room for it. It must never reserve anything.
    exclusionMode: ExclusionMode.Normal
    exclusiveZone: 0

    color: "transparent"
    visible: lcfg.enabled && shouldShow
    WlrLayershell.keyboardFocus: shouldShow ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    // Only the card takes input; the rest of the tall window is click-through.
    mask: Region {
        item: view
    }

    ModuleOmniboxView {
        id: view

        x: 0
        width: parent.width
        height: view.preferredHeight

        // Apps mode: top edge on the Keybinds line. Every other mode: centered on the free
        // area, so it grows from the middle. compactBlend glides between the two, and the
        // card never leaves the window.
        y: {
            const pinned = Math.max(0, Math.min(root.height - height, root.pinnedY));
            const centered = Math.max(0, Math.min(root.height - height, root.centerY - height / 2));
            return Math.round(pinned + root.compactBlend * (centered - pinned));
        }

        // The window stays put, so this is the one place growth is animated: same
        // config-backed easing as the notification and control-center cards. It only
        // runs while the omnibox is open, so reopening never animates from a stale size.
        Behavior on height {
            enabled: root.shouldShow

            NumberAnimation {
                duration: ComponentMaterial3Anim.presets.standard.duration
                easing.type: ComponentMaterial3Anim.presets.standard.easing
            }
        }

        colors: root.colors
        entries: root.visibleEntries
        shouldShow: root.shouldShow
        interactive: true

        onEntryActivated: entry => ServiceOmnibox.launch(entry)
        onCloseRequested: root.closeOmnibox()
    }
}
