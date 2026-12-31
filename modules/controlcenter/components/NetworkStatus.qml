import QtQuick 6.10
import QtQuick.Layouts 6.10
import Quickshell
import "../../.."

Item {
    id: root

    readonly property var cfg: Config
    readonly property var network: ServiceNetworkStatus
    readonly property var vpn: ServiceVpn
    property var colors: ServiceColors

    Layout.fillWidth: true
    Layout.preferredHeight: Appearance.ui.controlCenter.statsHeight

    Rectangle {
        anchors.fill: parent
        radius: Appearance.ui.controlCenter.cardRadius + Appearance.ui.controlCenter.cardRadiusOffset
        color: colors.surfaceContainerHigh

        RowLayout {
            anchors.fill: parent
            anchors.margins: Appearance.space.normal

            Item {
                Layout.fillWidth: true
            }

            StatItem {
                icon: "󰖩"
                label: "NET"
                value: network.qualityScore
                display: network.online ? network.quality.toUpperCase() : "OFF"
                accentColor: !network.online || network.quality === "bad" ? colors.error : colors.surfaceContent
            }

            Item {
                Layout.fillWidth: true
            }

            Rectangle {
                width: 1
                height: Appearance.ui.controlCenter.statsDividerHeight
                color: Qt.rgba(colors.surfaceContent.r, colors.surfaceContent.g, colors.surfaceContent.b, Appearance.stateOpacity.divider)
            }

            Item {
                Layout.fillWidth: true
            }

            StatItem {
                icon: "󰒍"
                label: "DOWN"
                value: network.speedValue
                display: network.speedLabel
                accentColor: colors.surfaceContent
            }

            Item {
                Layout.fillWidth: true
            }

            Rectangle {
                width: 1
                height: Appearance.ui.controlCenter.statsDividerHeight
                color: Qt.rgba(colors.surfaceContent.r, colors.surfaceContent.g, colors.surfaceContent.b, Appearance.stateOpacity.divider)
            }

            Item {
                Layout.fillWidth: true
            }

            StatItem {
                icon: vpn.vpnOn ? "󰌆" : "󰌙"
                label: "VPN"
                value: vpn.vpnOn ? 100 : 0
                display: vpn.vpnOn ? "ON" : "OFF"
                accentColor: vpn.vpnOn ? colors.surfaceContent : colors.error
            }

            Item {
                Layout.fillWidth: true
            }
        }
    }

    component StatItem: ColumnLayout {
        property string icon
        property string label
        property real value
        property string display
        property color accentColor

        spacing: Appearance.space.tiny

        Text {
            Layout.alignment: Qt.AlignHCenter
            text: label
            font.family: Appearance.fontFamily
            font.pixelSize: Appearance.typography.workspace.size
            font.weight: Font.Medium
            color: colors.surfaceVariantContent
            font.letterSpacing: 1
        }

        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: Appearance.space.compact

            Text {
                text: icon
                font.family: Appearance.materialIconFont
                font.pixelSize: Appearance.typography.status.size + 3
                color: colors.surfaceContent
            }

            Text {
                text: display
                font.family: Appearance.fontFamily
                font.pixelSize: Appearance.typography.status.size + 3
                font.weight: Font.Black
                color: accentColor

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
