import QtQuick 6.10
import QtQuick.Layouts 6.10
import Quickshell
import "../../.."

Item {
    id: root

    readonly property var cfg: Config
    property var colors: ServiceColors
    readonly property bool isHovered: mouseArea.containsMouse
    readonly property var bluetooth: ServiceBluetooth
    readonly property bool hasConnection: bluetooth.hasConnection
    readonly property bool isEnabled: bluetooth.isEnabled
    readonly property string deviceName: bluetooth.deviceName
    readonly property int deviceCount: bluetooth.deviceCount

    implicitWidth: bluetoothRow.implicitWidth
    implicitHeight: cfg.bar.indicators.iconHeight

    RowLayout {
        id: bluetoothRow
        anchors.centerIn: parent
        spacing: cfg.spacing.tiny

        Text {
            id: bluetoothIcon
            Layout.alignment: Qt.AlignVCenter

            text: {
                if (!isEnabled)
                    return "󰂲";
                if (hasConnection)
                    return "󰂱";
                return "󰂯";
            }

            font.family: cfg.appearance.materialIconFont
            font.pixelSize: cfg.bar.indicators.iconSize

            color: {
                if (!isEnabled)
                    return Qt.rgba(colors.surfaceContent.r, colors.surfaceContent.g, colors.surfaceContent.b, cfg.stateOpacity.disabledContainer);
                if (isHovered)
                    return colors.primary;
                if (hasConnection)
                    return Qt.rgba(colors.surfaceContent.r, colors.surfaceContent.g, colors.surfaceContent.b, cfg.stateOpacity.subtle);
                return Qt.rgba(colors.surfaceContent.r, colors.surfaceContent.g, colors.surfaceContent.b, cfg.stateOpacity.medium);
            }

            Behavior on color {
                ColorAnimation {
                    duration: ComponentMaterial3Anim.duration.fast
                }
            }

            scale: isHovered ? 1.05 : 1.0
            Behavior on scale {
                NumberAnimation {
                    duration: ComponentMaterial3Anim.duration.quick
                }
            }
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        anchors.margins: -cfg.spacing.tiny
        cursorShape: Qt.PointingHandCursor
        hoverEnabled: true

        onClicked: ServiceBar.togglePopup("bluetooth")
    }
}
