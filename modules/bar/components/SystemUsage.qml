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
        spacing: cfg.spacing.lg

        RowLayout {
            spacing: cfg.spacing.tiny

            Text {
                text: "󰘚"
                font.family: cfg.appearance.materialIconFont
                font.pixelSize: cfg.bar.indicators.iconSize
                color: colors.surfaceContent

                Behavior on color {
                    ColorAnimation {
                        duration: ComponentMaterial3Anim.duration.gentle
                        easing.type: ComponentMaterial3Anim.easing.standard
                    }
                }
            }

            Text {
                text: system.cpuLabel
                font.family: cfg.fontFamily
                font.pixelSize: cfg.bar.indicators.smallValueSize
                font.weight: Font.Medium
                color: colors.surfaceContent
            }
        }

        Rectangle {
            width: 1
            height: cfg.bar.indicators.separatorHeight
            color: Qt.rgba(colors.surfaceContent.r, colors.surfaceContent.g, colors.surfaceContent.b, cfg.stateOpacity.border)
        }

        RowLayout {
            spacing: cfg.spacing.tiny

            Text {
                text: "󰍛"
                font.family: cfg.appearance.materialIconFont
                font.pixelSize: cfg.bar.indicators.iconSize
                color: colors.surfaceContent

                Behavior on color {
                    ColorAnimation {
                        duration: ComponentMaterial3Anim.duration.gentle
                        easing.type: ComponentMaterial3Anim.easing.standard
                    }
                }
            }

            Text {
                text: system.memLabel
                font.family: cfg.fontFamily
                font.pixelSize: cfg.bar.indicators.smallValueSize
                font.weight: Font.Medium
                color: colors.surfaceContent
            }
        }
    }
}
