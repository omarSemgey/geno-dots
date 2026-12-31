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
    readonly property var translator: ServiceTranslator

    readonly property bool showing: ServiceOsd.isShowing("translator")

    WlrLayershell.layer: WlrLayer.Overlay

    visible: ServiceOsd.visible("translator") || container.opacity > 0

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

        target: translator

        function onTranslationReceived(text) {
            root.show();
        }
    }

    function show() {
        ServiceOsd.show("translator");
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

            Rectangle {

                Layout.preferredWidth: root.ocfg.height - root.ocfg.padding / 2

                Layout.preferredHeight: root.ocfg.height - root.ocfg.padding / 2

                radius: Appearance.shape.card

                color: Qt.rgba(colors.surfaceContent.r, colors.surfaceContent.g, colors.surfaceContent.b, Appearance.stateOpacity.hover)

                Text {

                    anchors.centerIn: parent

                    text: "󰗊"

                    font.family: Appearance.materialIconFont

                    font.pixelSize: root.ocfg.iconSize

                    color: colors.primary
                }
            }

            Text {

                Layout.fillWidth: true

                text: translator.translation

                color: colors.surfaceContent

                font.family: Appearance.font.family

                font.pixelSize: root.ocfg.titleSize

                font.weight: Font.DemiBold

                wrapMode: Text.Wrap

                maximumLineCount: 2

                elide: Text.ElideRight
            }
        }
    }
}
