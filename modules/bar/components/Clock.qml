import QtQuick 6.10
import QtQuick.Layouts 6.10
import "../../.."

Item {
    id: root

    property var colors: ServiceColors

    readonly property var cfg: Config
    readonly property var bcfg: cfg.bar.clock

    implicitWidth: clockRow.implicitWidth
    implicitHeight: clockRow.implicitHeight

    Row {
        id: clockRow
        anchors.centerIn: parent
        spacing: bcfg.spacing

        Row {
            anchors.verticalCenter: parent.verticalCenter
            spacing: bcfg.timeSpacing

            Text {
                id: hoursText
                text: ServiceTime.format("h")
                color: colors.surfaceContent
                font.pixelSize: bcfg.fontPixelSize
                font.weight: Font.Bold
                font.family: bcfg.fontFamily
                font.letterSpacing: bcfg.letterSpacing
            }

            Text {
                id: colonSeparator
                text: ":"
                color: colors.primary
                font.pixelSize: bcfg.fontPixelSize
                font.weight: Font.Bold
                font.family: bcfg.fontFamily
                opacity: ServiceTime.colonVisible ? 1.0 : bcfg.colonDimOpacity
            }

            Text {
                id: minutesText
                text: ServiceTime.format("mm")
                color: colors.surfaceContent
                font.pixelSize: bcfg.fontPixelSize
                font.weight: Font.Bold
                font.family: bcfg.fontFamily
                font.letterSpacing: bcfg.letterSpacing
            }
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: ServiceTime.format("ddd d")
            color: Qt.rgba(colors.surfaceContent.r, colors.surfaceContent.g, colors.surfaceContent.b, root.bcfg.dateOpacity)
            font.pixelSize: bcfg.datePixelSize
            font.weight: Font.Medium
            font.family: bcfg.fontFamily
        }
    }

    MouseArea {
        anchors.fill: parent
        anchors.margins: bcfg.hitMargin
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton

        onClicked: mouse => {
            if (mouse.button === Qt.RightButton)
                ServiceShellState.toggle("omnibox");
            else
                ServiceShellState.toggle("calendar");
        }
    }
}
