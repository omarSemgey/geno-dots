import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import QtQuick
import QtQuick.Layouts
import "../.."

// Plain-Item version of the brightness OSD content, so it can be embedded in the
// wallpaper-selector palette preview as well as in the real PanelWindow.
Item {
    id: root

    // The live window binds these to the real services; the preview injects a candidate palette.
    property var colors: ServiceColors
    readonly property var cfg: Config
    readonly property var ocfg: Appearance.ui.osd

    property bool showing: false
    property int value: 50
    property bool interactive: true
    property string targetScreenName: ""
    property bool available: true

    readonly property var brightnessService: ServiceBrightness

    // Names used by the copied UI block
    property alias currentBrightness: root.value

    // Exposed so the PanelWindow's input mask can still follow the container.
    readonly property alias containerItem: container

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
                if (!root.interactive || !root.available)
                    return;
                if (wheel.angleDelta.y > 0)
                    brightnessService.increaseForScreen(root.targetScreenName);
                else
                    brightnessService.decreaseForScreen(root.targetScreenName);
            }

            onClicked: {
                if (!root.interactive || !root.available)
                    return;
                brightnessService.toggleLowestForScreen(root.targetScreenName);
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
                text: {
                    if (root.currentBrightness >= 75)
                        return "󰃠";
                    if (root.currentBrightness >= 50)
                        return "󰃟";
                    if (root.currentBrightness >= 25)
                        return "󰃞";
                    return "󰃝";
                }

                font.family: Appearance.materialIconFont
                color: root.available ? colors.primary : Qt.rgba(colors.primary.r, colors.primary.g, colors.primary.b, Appearance.stateOpacity.muted)
                font.pixelSize: root.ocfg.iconSize
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: root.ocfg.sliderHeight
                radius: root.ocfg.sliderRadius
                color: Qt.rgba(colors.surfaceContent.r, colors.surfaceContent.g, colors.surfaceContent.b, Appearance.stateOpacity.focus)

                Rectangle {
                    width: root.available ? parent.width * (root.currentBrightness / Appearance.ui.osd.brightnessMax) : 0
                    height: parent.height
                    radius: root.ocfg.sliderRadius
                    color: colors.primary

                    Behavior on width {
                        NumberAnimation {
                            duration: ComponentMaterial3Anim.presets.micro.duration
                            easing.type: ComponentMaterial3Anim.presets.standard.easing
                        }
                    }
                }

                Rectangle {
                    visible: root.available
                    width: root.ocfg.sliderDotSize * 2 + 2
                    height: root.ocfg.sliderDotSize * 2 + 2
                    radius: root.ocfg.sliderDotRadius * 2
                    x: root.available ? Math.max(0, Math.min(parent.width - width, parent.width * (root.currentBrightness / Appearance.ui.osd.brightnessMax) - width / 2)) : 0
                    y: (parent.height - height) / 2
                    color: colors.primary
                    border.width: Appearance.ui.osd.sliderActiveBorderWidth
                    border.color: colors.surfaceContainerHigh
                }
            }

            Text {
                text: root.available ? root.currentBrightness + "%" : "—"
                color: root.available ? colors.surfaceContent : Qt.rgba(colors.surfaceContent.r, colors.surfaceContent.g, colors.surfaceContent.b, Appearance.stateOpacity.muted)
                font.family: Appearance.font.family
                font.pixelSize: root.ocfg.titleSize
                font.weight: Font.DemiBold
                Layout.preferredWidth: root.ocfg.valueLabelWidth
                horizontalAlignment: Text.AlignRight
            }
        }
    }
}
