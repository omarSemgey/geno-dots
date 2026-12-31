import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts
import "../.."

PanelWindow {
    id: root
    property var colors: ServiceColors
    screen: ServiceScreens.focusedScreen

    readonly property var cfg: Config
    readonly property var ocfg: Appearance.ui.osd
    readonly property var audio: ServiceAudio

    readonly property bool showing: ServiceOsd.isShowing("mic")

    property bool currentMuted: false
    property bool previousMuted: false

    visible: !ServiceOsd.translatorActive && (ServiceOsd.visible("mic") || container.opacity > 0)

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

    WlrLayershell.layer: WlrLayer.Overlay

    mask: Region {
        item: showing ? container : null
    }

    Connections {
        target: audio

        function onSourceMutedChanged() {
            root.currentMuted = audio.sourceMuted;

            if (root.currentMuted !== root.previousMuted)
                root.show();

            root.previousMuted = root.currentMuted;
        }
    }

    Component.onCompleted: {
        currentMuted = audio.sourceMuted;
        previousMuted = currentMuted;
    }

    function show() {
        ServiceOsd.show("mic");
    }

    Rectangle {
        id: container

        anchors.fill: parent

        radius: root.ocfg.cornerRadius

        color: Qt.rgba(colors.surfaceContainerHigh.r, colors.surfaceContainerHigh.g, colors.surfaceContainerHigh.b, root.ocfg.opacity)

        border.width: Appearance.border.standard
        border.color: colors.outlineVariant

        opacity: root.showing ? 1 : 0
        scale: root.showing ? 1 : root.ocfg.hideScale

        transformOrigin: Item.Center

        Behavior on opacity {
            NumberAnimation {
                duration: ComponentMaterial3Anim.feature.osd
                easing.type: Easing.BezierSpline
                easing.bezierCurve: root.showing ? ComponentMaterial3Anim.presets.spatial.curve : ComponentMaterial3Anim.presets.spatial.exitCurve
            }
        }

        Behavior on scale {
            NumberAnimation {
                duration: ComponentMaterial3Anim.feature.osd
                easing.type: Easing.BezierSpline
                easing.bezierCurve: root.showing ? ComponentMaterial3Anim.presets.spatial.curve : ComponentMaterial3Anim.presets.spatial.exitCurve
            }
        }

        RowLayout {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: root.ocfg.padding
            anchors.rightMargin: root.ocfg.padding
            anchors.verticalCenter: parent.verticalCenter

            spacing: root.ocfg.spacing

            Text {
                text: root.currentMuted ? "󰍭" : "󰍬"

                font.family: Appearance.materialIconFont
                font.pixelSize: root.ocfg.iconSize

                color: root.currentMuted ? Qt.rgba(colors.surfaceContent.r, colors.surfaceContent.g, colors.surfaceContent.b, Appearance.stateOpacity.muted) : colors.primary
            }

            ColumnLayout {
                Layout.fillWidth: true

                spacing: Appearance.ui.osd.tightSpacing

                Text {
                    text: root.currentMuted ? "Microphone muted" : "Microphone unmuted"

                    color: colors.surfaceContent

                    font.family: Appearance.font.family
                    font.pixelSize: root.ocfg.titleSize
                    font.weight: Font.DemiBold
                }

                Text {
                    text: root.currentMuted ? "Input is disabled" : "Input is enabled"

                    color: Qt.rgba(colors.surfaceContent.r, colors.surfaceContent.g, colors.surfaceContent.b, Appearance.stateOpacity.subtle)

                    font.family: Appearance.font.family
                    font.pixelSize: root.ocfg.bodySize
                }
            }
        }
    }
}
