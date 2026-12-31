import QtQuick 6.10
import Quickshell
import Quickshell.Wayland
import "../.."

PanelWindow {
    id: root

    readonly property var cfg: Config
    readonly property var ccfg: Appearance.ui.controlCenter
    property var colors: ServiceColors
    readonly property var network: ServiceNetwork
    readonly property var brightness: ServiceBrightness
    readonly property var notifs: ServiceNotifs
    readonly property var recorder: ServiceScreenRecorder
    readonly property var clock: ServiceTime
    readonly property var vpn: ServiceVpn
    property var controlCenterService: ServiceControlCenter

    property bool shouldShow: controlCenterService.visible
    property var targetScreen: ServiceScreens.screenUnderCursor()

    onShouldShowChanged: {
        if (shouldShow) {
            ServiceScreens.refreshCursorScreen();
            targetScreen = ServiceScreens.screenUnderCursor();
            root.brightness.setTargetScreen(targetScreen?.name ?? "");
        } else {
            view.resetMenus();
        }
    }

    Connections {
        target: ServiceScreens

        function onCursorScreenNameChanged() {
            if (!root.shouldShow)
                return;
            root.targetScreen = ServiceScreens.screenUnderCursor();
            root.brightness.setTargetScreen(root.targetScreen?.name ?? "");
        }
    }

    screen: root.targetScreen

    anchors {
        top: true
        right: true
    }
    margins {
        right: ccfg.margin
        top: ccfg.margin
    }

    implicitWidth: ccfg.width
    implicitHeight: Math.min(ccfg.maxHeight, screen.height - 40)
    color: "transparent"
    visible: shouldShow || view.contentOpacity > 0

    WlrLayershell.keyboardFocus: shouldShow ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    ModuleControlCenterView {
        id: view
        anchors.fill: parent

        colors: root.colors
        cfg: root.cfg
        ccfg: root.ccfg
        network: root.network
        brightness: root.brightness
        notifs: root.notifs
        recorder: root.recorder
        clock: root.clock
        vpn: root.vpn
        controlCenterService: root.controlCenterService
        shouldShow: root.shouldShow
        targetScreen: root.targetScreen
    }
}
