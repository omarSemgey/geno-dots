import QtQuick
import Quickshell
import "../../.."

Item {
    id: root

    property var colors: ServiceColors
    readonly property var cfg: Config
    implicitWidth: cfg.bar.indicators.languageWidth
    implicitHeight: cfg.bar.indicators.languageHeight

    Text {
        anchors.fill: parent
        text: ServiceKeyboard.shortLabel
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        color: colors.surfaceContent
        font.family: cfg.bar.clock.fontFamily
        font.pixelSize: cfg.bar.clock.fontPixelSize
        font.bold: true
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor

        onClicked: ServiceKeyboard.switchLayout()
    }
}
