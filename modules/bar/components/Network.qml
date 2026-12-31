import QtQuick 6.10
import QtQuick.Layouts 6.10
import Quickshell
import "../../.."

Item {
    id: root

    readonly property var cfg: Config
    property var colors: ServiceColors
    readonly property var network: ServiceNetwork
    readonly property var status: ServiceNetworkStatus
    readonly property bool isHovered: mouseArea.containsMouse
    readonly property bool isConnected: network.active !== null
    readonly property bool isEnabled: network.wifiEnabled
    readonly property bool noInternet: isEnabled && isConnected && (status.internetOff || !status.online)
    readonly property int signalStrength: isConnected ? network.active.strength : 0
    readonly property string networkName: isConnected ? (network.active.ssid ?? "Connected") : ""

    implicitWidth: networkRow.implicitWidth
    implicitHeight: cfg.bar.indicators.iconHeight

    RowLayout {
        id: networkRow
        anchors.centerIn: parent
        spacing: Appearance.space.tiny

        Text {
            id: wifiIcon
            Layout.alignment: Qt.AlignVCenter
            text: {
                if (!isEnabled)
                    return "󰖪";
                if (!isConnected)
                    return "󰖪";
                if (noInternet)
                    return cfg.notifications.internetIcons.bad;
                if (signalStrength >= 75)
                    return "󰤨";
                if (signalStrength >= 50)
                    return "󰤥";
                if (signalStrength >= 25)
                    return "󰤢";
                return "󰤟";
            }
            font.family: Appearance.materialIconFont
            font.pixelSize: cfg.bar.indicators.iconSize
            color: {
                if (!isEnabled)
                    return Qt.rgba(colors.surfaceContent.r, colors.surfaceContent.g, colors.surfaceContent.b, Appearance.stateOpacity.disabledContainer);
                if (!isConnected)
                    return Qt.rgba(colors.surfaceContent.r, colors.surfaceContent.g, colors.surfaceContent.b, Appearance.stateOpacity.dim);
                if (noInternet)
                    return colors.error;
                if (isHovered)
                    return colors.primary;
                return Qt.rgba(colors.surfaceContent.r, colors.surfaceContent.g, colors.surfaceContent.b, Appearance.stateOpacity.subtle);
            }
            Behavior on color {
                ColorAnimation {
                    duration: ComponentMaterial3Anim.presets.quick.duration
                    easing.type: ComponentMaterial3Anim.presets.quick.easing
                }
            }
            scale: isHovered ? 1.05 : 1.0
            Behavior on scale {
                NumberAnimation {
                    duration: ComponentMaterial3Anim.presets.micro.duration
                    easing.type: ComponentMaterial3Anim.presets.micro.easing
                }
            }
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        anchors.margins: -Appearance.space.tiny
        cursorShape: Qt.PointingHandCursor
        hoverEnabled: true
        onClicked: ServiceBar.togglePopup("network")
    }
}
