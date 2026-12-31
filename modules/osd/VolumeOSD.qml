import Quickshell
import Quickshell.Wayland
import QtQuick
import "../.."

PanelWindow {
    id: root
    property var colors: ServiceColors
    screen: ServiceScreens.focusedScreen

    readonly property var cfg: Config
    readonly property var ocfg: Appearance.ui.osd

    readonly property bool showing: ServiceOsd.isShowing("volume")

    readonly property var audio: ServiceAudio
    property int currentVolume: 0
    property bool currentMuted: false
    property int prevVolume: -1
    property bool prevMuted: false

    WlrLayershell.layer: WlrLayer.Overlay

    visible: !ServiceOsd.translatorActive && (ServiceOsd.visible("volume") || (view.containerItem && view.containerItem.opacity > 0))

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

    Connections {
        target: audio

        function onPercentageChanged() {
            root.currentVolume = audio.percentage;
            if (prevVolume !== -1 && root.currentVolume !== prevVolume)
                root.show();
            prevVolume = root.currentVolume;
        }

        function onMutedChanged() {
            root.currentMuted = audio.muted;
            if (root.currentMuted !== prevMuted)
                root.show();
            prevMuted = root.currentMuted;
        }
    }

    Component.onCompleted: {
        root.currentVolume = audio.percentage;
        root.currentMuted = audio.muted;
        prevVolume = root.currentVolume;
        prevMuted = root.currentMuted;
    }

    function show() {
        ServiceOsd.show("volume");
    }

    ModuleVolumeOsdView {
        id: view
        anchors.fill: parent
        colors: root.colors
        showing: root.showing
        value: root.currentVolume
        muted: root.currentMuted
    }
}
