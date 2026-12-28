import QtQuick
import "../.."

Rectangle {
    id: btn
    property string label: ""
    property color accent: Config.palette.accent
    property bool primary: false
    signal clicked

    implicitWidth: caption.implicitWidth + 32
    implicitHeight: 36
    radius: height / 2
    border.width: 1
    border.color: Qt.rgba(Config.palette.cream.r, Config.palette.cream.g, Config.palette.cream.b, Config.stateOpacity.focus)
    color: primary ? Qt.rgba(accent.r, accent.g, accent.b, area.containsMouse ? Config.stateOpacity.focusRing : Config.stateOpacity.hoverStrong) : Qt.rgba(Config.palette.cream.r, Config.palette.cream.g, Config.palette.cream.b, area.containsMouse ? Config.stateOpacity.hover : Config.stateOpacity.indicator)

    Text {
        id: caption
        anchors.centerIn: parent
        text: btn.label
        color: Config.palette.cream
        font.family: Config.musicPlayer.bodyFont
        font.pixelSize: Config.typography.meta.size
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: btn.clicked()
    }
}
