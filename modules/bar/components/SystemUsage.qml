import QtQuick 6.10
import QtQuick.Layouts 6.10
import Quickshell
import "../../.."

Item {
    id: root

    readonly property var cfg: Config
    property var colors: ServiceColors
    readonly property var system: ServiceSystemUsage
    readonly property bool isHovered: mouseArea.containsMouse

    implicitWidth: systemRow.implicitWidth
    implicitHeight: systemRow.implicitHeight

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
    }

    RowLayout {
        id: systemRow
        anchors.centerIn: parent
        spacing: Appearance.space.relaxed

        RowLayout {
            spacing: Appearance.space.tiny

            Text {
                text: "󰘚"
                font.family: Appearance.materialIconFont
                font.pixelSize: cfg.bar.indicators.iconSize
                color: colors.surfaceContent

                Behavior on color {
                    ColorAnimation {
                        duration: ComponentMaterial3Anim.presets.emphasized.duration
                        easing.type: ComponentMaterial3Anim.presets.standard.easing
                    }
                }
            }

            Text {
                text: system.cpuLabel
                font.family: Appearance.fontFamily
                font.pixelSize: cfg.bar.indicators.smallValueSize
                font.weight: Font.Medium
                color: colors.surfaceContent
            }
        }

        Rectangle {
            width: 1
            height: cfg.bar.indicators.separatorHeight
            color: Qt.rgba(colors.surfaceContent.r, colors.surfaceContent.g, colors.surfaceContent.b, Appearance.stateOpacity.border)
        }

        RowLayout {
            spacing: Appearance.space.tiny

            Text {
                text: "󰍛"
                font.family: Appearance.materialIconFont
                font.pixelSize: cfg.bar.indicators.iconSize
                color: colors.surfaceContent

                Behavior on color {
                    ColorAnimation {
                        duration: ComponentMaterial3Anim.presets.emphasized.duration
                        easing.type: ComponentMaterial3Anim.presets.standard.easing
                    }
                }
            }

            Text {
                text: system.memLabel
                font.family: Appearance.fontFamily
                font.pixelSize: cfg.bar.indicators.smallValueSize
                font.weight: Font.Medium
                color: colors.surfaceContent
            }
        }
    }
}
