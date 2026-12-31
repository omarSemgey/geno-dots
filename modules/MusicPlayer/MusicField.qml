pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import "../.."

TextField {
    id: field
    property color accent: Appearance.palette.accent
    readonly property color bone: Appearance.palette.cream

    implicitHeight: Appearance.ui.musicPlayer.fieldHeight
    leftPadding: Appearance.ui.musicPlayer.fieldPaddingX
    rightPadding: Appearance.ui.musicPlayer.fieldPaddingX
    color: bone
    font.family: Appearance.ui.musicPlayer.bodyFont
    font.pixelSize: Appearance.typography.meta.size
    placeholderTextColor: Qt.rgba(bone.r, bone.g, bone.b, Appearance.stateOpacity.medium)
    selectionColor: accent
    selectedTextColor: bone
    selectByMouse: true
    background: Rectangle {
        radius: Appearance.ui.musicPlayer.listRowRadius
        color: Qt.rgba(field.bone.r, field.bone.g, field.bone.b, Appearance.stateOpacity.indicator)
        border.width: Appearance.border.standard
        border.color: field.activeFocus ? Qt.rgba(field.accent.r, field.accent.g, field.accent.b, Appearance.stateOpacity.focusRing) : Qt.rgba(field.bone.r, field.bone.g, field.bone.b, Appearance.stateOpacity.focus)
    }
}
