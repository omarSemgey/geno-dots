pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import "../.."

Scope {
    id: root

    property var backend
    property bool shown: false
    property string screenName: ""
    // When false, the window only takes the keyboard while the pointer is over its
    // monitor, so the other monitor is never locked out.
    property bool keyboardExclusive: true
    signal aboutToShow
    signal closeRequested

    readonly property var targetScreen: screenName.length > 0 ? ServiceScreens.screenNamed(screenName) : ServiceScreens.focusedScreen

    onShownChanged: if (shown)
        aboutToShow()

    PanelWindow {
        id: win
        visible: root.shown
        screen: root.targetScreen
        color: Appearance.palette.background
        anchors {
            top: true
            left: true
            right: true
            bottom: true
        }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "music-player"
        WlrLayershell.keyboardFocus: !win.visible ? WlrKeyboardFocus.None : root.keyboardExclusive || view.pointerInside ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        ModulePlayerView {
            id: view
            anchors.fill: parent
            backend: root.backend
            active: win.visible
            onCloseRequested: root.closeRequested()
        }
    }
}
