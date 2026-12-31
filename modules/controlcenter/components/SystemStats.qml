import QtQuick 6.10
import QtQuick.Layouts 6.10
import Quickshell
import "../../.."

Item {
    id: root

    readonly property var cfg: Config
    property var colors: ServiceColors
    readonly property var systemUsage: ServiceSystemUsage

    readonly property color surfaceContainerHigh: colors.surfaceContainerHigh
    readonly property color surfaceContent: colors.surfaceContent
    readonly property color surfaceVariantContent: colors.surfaceVariantContent

    Layout.fillWidth: true
    Layout.preferredHeight: Appearance.ui.controlCenter.statsHeight

    Rectangle {
        anchors.fill: parent
        radius: Appearance.ui.controlCenter.cardRadius + Appearance.ui.controlCenter.cardRadiusOffset
        color: root.surfaceContainerHigh

        RowLayout {
            anchors.fill: parent
            anchors.margins: Appearance.space.normal
            spacing: 0

            Item {
                Layout.fillWidth: true
            }

            StatItem {
                label: "USAGE"
                value: root.systemUsage.usageValue
                displayText: root.systemUsage.usageLabel
                accentColor: root.systemUsage.cpuAlert ? colors.error : colors.primary
            }

            Item {
                Layout.fillWidth: true
            }

            Rectangle {
                width: 1
                height: Appearance.ui.controlCenter.statsDividerHeight
                color: Qt.rgba(root.surfaceContent.r, root.surfaceContent.g, root.surfaceContent.b, Appearance.stateOpacity.divider)
            }

            Item {
                Layout.fillWidth: true
            }

            StatItem {
                label: "RAM"
                value: root.systemUsage.memValue
                displayText: root.systemUsage.memGbLabel
                accentColor: root.systemUsage.memAlert ? colors.error : colors.primary
            }

            Item {
                Layout.fillWidth: true
            }

            Rectangle {
                width: 1
                height: Appearance.ui.controlCenter.statsDividerHeight
                color: Qt.rgba(root.surfaceContent.r, root.surfaceContent.g, root.surfaceContent.b, Appearance.stateOpacity.divider)
            }

            Item {
                Layout.fillWidth: true
            }

            StatItem {
                label: "TEMP"
                value: root.systemUsage.tempValue
                displayText: root.systemUsage.tempDetailLabel
                accentColor: root.systemUsage.tempAlert ? colors.error : root.systemUsage.tempWarm ? colors.tertiary : colors.primary
            }

            Item {
                Layout.fillWidth: true
            }
        }
    }

    component StatItem: ColumnLayout {
        property string label
        property real value
        property string displayText
        property color accentColor

        spacing: Appearance.ui.controlCenter.statsSpacing

        Text {
            Layout.alignment: Qt.AlignHCenter
            text: label
            font.family: Appearance.fontFamily
            font.pixelSize: Appearance.typography.workspace.size
            font.weight: Font.Medium
            font.letterSpacing: 1.0
            color: root.surfaceVariantContent
        }

        Text {
            Layout.alignment: Qt.AlignHCenter
            text: displayText
            font.family: Appearance.fontFamily
            font.pixelSize: Appearance.typography.titleMedium.size
            font.weight: Font.Black
            color: root.surfaceContent

            Behavior on color {
                ColorAnimation {
                    duration: ComponentMaterial3Anim.presets.standard.duration
                    easing.type: ComponentMaterial3Anim.presets.standard.easing
                }
            }
        }

        Rectangle {
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: Appearance.ui.controlCenter.statsIconSize
            Layout.preferredHeight: Appearance.ui.controlCenter.statsTrackHeight
            radius: Appearance.ui.controlCenter.statsTrackRadius

            color: Qt.rgba(root.surfaceContent.r, root.surfaceContent.g, root.surfaceContent.b, Appearance.stateOpacity.divider)

            Rectangle {
                width: parent.width * Math.min(value / 100, 1.0)
                height: parent.height
                radius: Appearance.ui.controlCenter.statsTrackRadius
                color: accentColor

                Behavior on width {
                    NumberAnimation {
                        duration: ComponentMaterial3Anim.presets.spatial.duration
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: ComponentMaterial3Anim.presets.spatial.curve
                    }
                }

                Behavior on color {
                    ColorAnimation {
                        duration: ComponentMaterial3Anim.presets.standard.duration
                        easing.type: ComponentMaterial3Anim.presets.standard.easing
                    }
                }
            }
        }
    }
}
