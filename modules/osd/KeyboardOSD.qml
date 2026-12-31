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
    readonly property var keyboard: ServiceKeyboard

    readonly property bool showing: ServiceOsd.isShowing("keyboard")
    property string currentLayout: "English"

    WlrLayershell.layer: WlrLayer.Overlay

    visible: !ServiceOsd.translatorActive && (ServiceOsd.visible("keyboard") || container.opacity > 0)

    Connections {
        target: keyboard

        function onLayoutChanged() {
            root.show(keyboard.layout.includes("Arabic") ? "Arabic" : "English");
        }
    }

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
        item: root.showing ? container : null
    }

    function show(layout) {
        currentLayout = layout;
        ServiceOsd.show("keyboard");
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

            Text {
                text: "󰌌"

                font.family: Appearance.materialIconFont
                font.pixelSize: root.ocfg.keyboard.iconSize

                color: colors.primary
            }

            Text {
                text: root.currentLayout

                color: colors.surfaceContent

                font.family: Appearance.font.family
                font.pixelSize: root.ocfg.keyboard.titleSize
                font.weight: Font.DemiBold

                Layout.fillWidth: true
            }
        }
    }
}
