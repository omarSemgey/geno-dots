pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import "../.."

TextField {
    id: field
    property color accent: Config.palette.accent
    readonly property color bone: Config.palette.cream

    implicitHeight: 40
    leftPadding: 12
    rightPadding: 12
    color: bone
    font.family: Config.musicPlayer.bodyFont
    font.pixelSize: Config.typography.meta.size
    placeholderTextColor: Qt.rgba(bone.r, bone.g, bone.b, Config.stateOpacity.medium)
    selectionColor: accent
    selectedTextColor: bone
    selectByMouse: true
    background: Rectangle {
        radius: Config.musicPlayer.listRowRadius
        color: Qt.rgba(field.bone.r, field.bone.g, field.bone.b, Config.stateOpacity.indicator)
        border.width: 1
        border.color: field.activeFocus ? Qt.rgba(field.accent.r, field.accent.g, field.accent.b, Config.stateOpacity.focusRing) : Qt.rgba(field.bone.r, field.bone.g, field.bone.b, Config.stateOpacity.focus)
    }
}
