import QtQuick
import Quickshell
import Quickshell.Wayland

import "../.."

PanelWindow {
    screen: ServiceSettings.targetScreen
    // Stays mapped while the card fades out.
    visible: !ServiceSettings.picking && (ServiceSettings.visible || view.cardOpacity > 0)
    color: "transparent"

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "settings"
    WlrLayershell.keyboardFocus: ServiceSettings.visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    ModuleSettingsView {
        id: view

        anchors.fill: parent
    }
}
