import QtQuick
import Quickshell
import Quickshell.Wayland

import "../.."

PanelWindow {
    id: root

    screen: ServicePowerMenu.targetScreen

    visible: ServicePowerMenu.visible || view.opacity > 0
    color: "transparent"

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "powermenu"
    WlrLayershell.keyboardFocus: ServicePowerMenu.visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    ModulePowerMenuView {
        id: view

        anchors.fill: parent
        shown: ServicePowerMenu.visible
        options: ServicePowerMenu.options

        onAccepted: index => ServicePowerMenu.activate(index)
        onCloseRequested: ServicePowerMenu.close()
    }
}
