import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import "../.."

// Plain-Item version of the volume OSD content, so it can be embedded in the
// wallpaper-selector palette preview as well as in the real PanelWindow.
Item {
    id: root

    // The live window binds these to the real services; the preview injects a candidate palette.
    property var colors: ServiceColors
    readonly property var cfg: Config
    readonly property var ocfg: Appearance.ui.osd

    property bool showing: false
    property int value: 0
    property bool muted: false
    property bool interactive: true

    readonly property var audio: ServiceAudio

    // Names used by the copied UI block
    property alias currentVolume: root.value
    property alias currentMuted: root.muted

    // Exposed so the PanelWindow's input mask can still follow the container.
    readonly property alias containerItem: container

    // Same semantic as the audio mixer: past unity the level is a boost and
    // switches to the mixer's error colour. Muted styling stays untouched.
    readonly property bool boosted: audio.isBoosted(root.currentVolume)
    readonly property color levelColor: root.boosted ? colors.error : colors.primary

    Rectangle {
        id: container
        anchors.fill: parent
        radius: root.ocfg.cornerRadius
        color: Qt.rgba(colors.surfaceContainerHigh.r, colors.surfaceContainerHigh.g, colors.surfaceContainerHigh.b, root.ocfg.opacity)
        border.width: Appearance.border.standard
        border.color: colors.outlineVariant

        opacity: root.showing ? 1.0 : 0.0
        scale: root.showing ? 1.0 : root.ocfg.hideScale
        transformOrigin: Item.Center

        MouseArea {
            id: mouseArea
            anchors.fill: parent
            anchors.margins: Appearance.ui.osd.iconInset
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor

            onWheel: wheel => {
                if (!root.interactive)
                    return;
                if (wheel.angleDelta.y > 0) {
                    audio.increaseVolume();
                } else {
                    audio.decreaseVolume();
                }
            }

            onClicked: {
                if (!root.interactive)
                    return;
                audio.toggleMute();
            }
        }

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
                text: root.currentMuted ? "󰖁" : (root.currentVolume > 66 ? "󰕾" : (root.currentVolume > 33 ? "󰖀" : "󰕿"))
                font.family: Appearance.materialIconFont
                color: root.currentMuted ? Qt.rgba(colors.surfaceContent.r, colors.surfaceContent.g, colors.surfaceContent.b, Appearance.stateOpacity.muted) : root.levelColor
                font.pixelSize: root.ocfg.iconSize
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: root.ocfg.sliderHeight
                radius: root.ocfg.sliderRadius
                color: Qt.rgba(colors.surfaceContent.r, colors.surfaceContent.g, colors.surfaceContent.b, Appearance.stateOpacity.focus)

                Rectangle {
                    width: parent.width * (Math.min(root.currentVolume, Appearance.ui.osd.volumeMax) / Appearance.ui.osd.volumeMax)
                    height: parent.height
                    radius: root.ocfg.sliderRadius
                    color: root.currentMuted ? Qt.rgba(colors.surfaceContent.r, colors.surfaceContent.g, colors.surfaceContent.b, Appearance.stateOpacity.dim) : root.levelColor

                    Behavior on width {
                        NumberAnimation {
                            duration: ComponentMaterial3Anim.presets.micro.duration
                            easing.type: ComponentMaterial3Anim.presets.standard.easing
                        }
                    }

                    Behavior on color {
                        ColorAnimation {
                            duration: ComponentMaterial3Anim.presets.micro.duration
                            easing.type: ComponentMaterial3Anim.presets.micro.easing
                        }
                    }
                }

                Rectangle {
                    width: root.ocfg.sliderDotSize * 2 + 2
                    height: root.ocfg.sliderDotSize * 2 + 2
                    radius: root.ocfg.sliderDotRadius * 2
                    x: Math.max(0, Math.min(parent.width - width, parent.width * (Math.min(root.currentVolume, Appearance.ui.osd.volumeMax) / Appearance.ui.osd.volumeMax) - width / 2))
                    y: (parent.height - height) / 2
                    color: root.currentMuted ? Qt.rgba(colors.surfaceContent.r, colors.surfaceContent.g, colors.surfaceContent.b, Appearance.stateOpacity.muted) : root.levelColor
                    border.width: Appearance.ui.osd.sliderActiveBorderWidth
                    border.color: colors.surfaceContainerHigh
                }
            }

            Text {
                text: root.currentVolume + "%"
                color: colors.surfaceContent
                font.family: Appearance.font.family
                font.pixelSize: root.ocfg.titleSize
                font.weight: Font.DemiBold
                Layout.preferredWidth: root.ocfg.valueLabelWidth
                horizontalAlignment: Text.AlignRight
            }
        }
    }
}
