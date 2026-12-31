import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts
import "../.."

PanelWindow {
    id: root

    property var colors: ServiceColors
    screen: ServiceScreens.focusedScreen

    readonly property var cfg: Config
    readonly property var ocfg: Appearance.ui.osd
    readonly property var playerctl: ServicePlayerctl

    readonly property bool showing: ServiceOsd.isShowing("playerctl")

    visible: !ServiceOsd.translatorActive && (ServiceOsd.visible("playerctl") || container.opacity > 0)

    WlrLayershell.layer: WlrLayer.Overlay

    anchors {
        top: true
        right: true
    }
    margins {
        top: ocfg.marginTop
        right: ocfg.marginRight
    }

    implicitWidth: ocfg.width
    implicitHeight: ocfg.tallHeight
    color: "transparent"

    mask: Region {
        item: root.showing ? container : null
    }

    Connections {
        target: playerctl
        function onOsdRequested() {
            root.show();
        }
    }

    function show() {
        if (!playerctl.ready)
            return;
        ServiceOsd.show("playerctl");
    }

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

            Item {
                Layout.preferredWidth: root.ocfg.height - root.ocfg.padding / 2
                Layout.preferredHeight: root.ocfg.height - root.ocfg.padding / 2

                Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: Qt.rgba(colors.surfaceContent.r, colors.surfaceContent.g, colors.surfaceContent.b, Appearance.stateOpacity.hover)

                    Text {
                        anchors.centerIn: parent
                        visible: art.status !== Image.Ready
                        text: "󰝚"
                        font.family: Appearance.materialIconFont
                        font.pixelSize: root.ocfg.iconSize
                        color: colors.primary
                    }
                }

                ClippingWrapperRectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: "transparent"

                    Image {
                        id: art
                        anchors.fill: parent
                        source: playerctl.artUrl
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        smooth: true
                        opacity: status === Image.Ready ? 1 : 0

                        Behavior on opacity {
                            NumberAnimation {
                                duration: ComponentMaterial3Anim.presets.standard.duration
                                easing.type: ComponentMaterial3Anim.presets.standard.easing
                            }
                        }
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: Appearance.ui.osd.metaSpacing

                Text {
                    Layout.fillWidth: true
                    text: playerctl.title.length > 0 ? playerctl.title : "Unknown Title"
                    color: colors.surfaceContent
                    font.family: Appearance.font.family
                    font.pixelSize: root.ocfg.titleSize
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }

                Text {
                    Layout.fillWidth: true
                    text: playerctl.artist
                    color: Qt.rgba(colors.surfaceContent.r, colors.surfaceContent.g, colors.surfaceContent.b, Appearance.stateOpacity.soft)
                    font.family: Appearance.font.family
                    font.pixelSize: root.ocfg.bodySize
                    elide: Text.ElideRight
                }
            }

            Text {
                text: playerctl.playing ? "󰏤" : "󰐊"
                font.family: Appearance.materialIconFont
                font.pixelSize: root.ocfg.iconSize
                color: colors.primary
            }
        }
    }
}
