import QtQuick 6.10
import QtQuick.Layouts 6.10
import Quickshell
import "../../.."

Item {
    id: root

    readonly property var cfg: Config
    property var colors: ServiceColors
    readonly property bool isHovered: mouseArea.containsMouse
    readonly property var kdc: ServiceKdeConnect
    readonly property bool hasConnection: kdc.hasReachable
    readonly property bool hasPairRequest: kdc.hasPairRequest

    implicitWidth: iconRow.implicitWidth
    implicitHeight: cfg.bar.indicators.iconHeight

    RowLayout {
        id: iconRow
        anchors.centerIn: parent
        spacing: cfg.spacing.tiny

        Text {
            id: kdcIcon
            Layout.alignment: Qt.AlignVCenter

            text: hasConnection ? "󰄡" : "󰥐"

            font.family: cfg.appearance.materialIconFont
            font.pixelSize: cfg.bar.indicators.iconSize

            color: {
                if (isHovered || hasPairRequest)
                    return colors.primary;
                if (hasConnection)
                    return Qt.rgba(colors.surfaceContent.r, colors.surfaceContent.g, colors.surfaceContent.b, cfg.stateOpacity.subtle);
                return Qt.rgba(colors.surfaceContent.r, colors.surfaceContent.g, colors.surfaceContent.b, cfg.stateOpacity.dim);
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

            // A phone asking to pair is the only thing worth a mark on the icon.
            Rectangle {
                visible: hasPairRequest
                width: cfg.bar.kdeconnectPanel.badgeSize
                height: width
                radius: width / 2
                color: colors.primary
                anchors.top: parent.top
                anchors.right: parent.right
                anchors.topMargin: -1
                anchors.rightMargin: -2
            }
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        anchors.margins: -cfg.spacing.tiny
        cursorShape: Qt.PointingHandCursor
        hoverEnabled: true

        onClicked: ServiceBar.togglePopup("kdeconnect")
    }
}
