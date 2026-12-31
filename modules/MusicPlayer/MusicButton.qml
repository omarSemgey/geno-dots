import QtQuick
import "../.."

Rectangle {
    id: btn
    property string label: ""
    property color accent: Appearance.palette.accent
    property bool primary: false
    signal clicked

    implicitWidth: caption.implicitWidth + Appearance.ui.musicPlayer.buttonPaddingX * 2
    implicitHeight: Appearance.ui.musicPlayer.buttonHeight
    radius: height / 2
    border.width: Appearance.border.standard
    border.color: Qt.rgba(Appearance.palette.cream.r, Appearance.palette.cream.g, Appearance.palette.cream.b, Appearance.stateOpacity.focus)
    color: primary ? Qt.rgba(accent.r, accent.g, accent.b, area.containsMouse ? Appearance.stateOpacity.focusRing : Appearance.stateOpacity.hoverStrong) : Qt.rgba(Appearance.palette.cream.r, Appearance.palette.cream.g, Appearance.palette.cream.b, area.containsMouse ? Appearance.stateOpacity.hover : Appearance.stateOpacity.indicator)

    Text {
        id: caption
        anchors.centerIn: parent
        text: btn.label
        color: Appearance.palette.cream
        font.family: Appearance.ui.musicPlayer.bodyFont
        font.pixelSize: Appearance.typography.meta.size
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: btn.clicked()
    }
}
