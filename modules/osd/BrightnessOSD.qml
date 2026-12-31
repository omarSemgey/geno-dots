import Quickshell
import Quickshell.Wayland
import QtQuick
import "../.."

PanelWindow {
    id: root
    property var colors: ServiceColors
    screen: ServiceScreens.screenUnderCursor()

    readonly property var cfg: Config
    readonly property var ocfg: Appearance.ui.osd

    readonly property bool showing: ServiceOsd.isShowing("brightness")

    WlrLayershell.layer: WlrLayer.Overlay

    property int currentBrightness: 50
    property int prevBrightness: -1

    readonly property var brightnessService: ServiceBrightness
    visible: !ServiceOsd.translatorActive && (ServiceOsd.visible("brightness") || (view.containerItem && view.containerItem.opacity > 0))

    anchors {
        top: true
        right: true
    }

    margins {
        top: ocfg.marginTop
        right: ocfg.marginRight
    }

    implicitWidth: ocfg.width
    implicitHeight: ocfg.height
    color: "transparent"

    mask: Region {
        item: root.showing ? view.containerItem : null
    }

    readonly property string targetScreenName: ServiceScreens.cursorScreenName || (ServiceScreens.focusedScreen?.name ?? "")
    readonly property bool available: root.targetScreenName !== "" ? brightnessService.availableForScreen(root.targetScreenName) : brightnessService.targetDevice !== ""

    readonly property int pct: root.targetScreenName !== "" ? brightnessService.percentageForScreen(root.targetScreenName) : brightnessService.percentage

    onTargetScreenNameChanged: if (root.targetScreenName !== "")
        brightnessService.setTargetScreen(root.targetScreenName)

    Component.onCompleted: {
        ServiceScreens.refreshCursorScreen();
        if (root.targetScreenName !== "")
            brightnessService.setTargetScreen(root.targetScreenName);
    }

    onPctChanged: {
        if (pct !== root.currentBrightness)
            root.currentBrightness = pct;
    }

    onCurrentBrightnessChanged: {
        if (prevBrightness !== -1 && currentBrightness !== prevBrightness) {
            show();
        }
        prevBrightness = currentBrightness;
    }

    function show() {
        ServiceScreens.refreshCursorScreen();
        ServiceOsd.show("brightness");
    }

    ModuleBrightnessOsdView {
        id: view
        anchors.fill: parent
        colors: root.colors
        showing: root.showing
        value: root.currentBrightness
        targetScreenName: root.targetScreenName
        available: root.available
    }
}
