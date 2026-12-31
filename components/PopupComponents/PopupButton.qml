import QtQuick 6.10
import QtQuick.Layouts 6.10

import "../.."

Rectangle {
    id: root

    property var colors: ServiceColors
    readonly property var cfg: Config
    readonly property var pcfg: Appearance.ui.popup

    property string icon: ""
    property string text: ""

    property color accentColor: colors.primary

    property bool active: false
    property bool hovered: false

    signal clicked

    function a(c, x) {
        return Qt.rgba(c.r, c.g, c.b, x);
    }

    Layout.fillWidth: true
    Layout.preferredHeight: pcfg.buttonHeight

    radius: pcfg.buttonRadius

    color: active ? a(accentColor, Appearance.stateOpacity.pressedStrong) : hovered ? a(accentColor, Appearance.stateOpacity.selectedSoft) : a(colors.surfaceContainerHigh, Appearance.stateOpacity.focusRing)

    border.width: Appearance.border.standard
    border.color: a(accentColor, active ? 0.5 : hovered ? 0.35 : 0.22)

    scale: press.pressed ? 0.985 : 1

    Behavior on color {
        ColorAnimation {
            duration: ComponentMaterial3Anim.presets.quick.duration
            easing.type: ComponentMaterial3Anim.presets.quick.easing
        }
    }
    Behavior on border.color {
        ColorAnimation {
            duration: ComponentMaterial3Anim.presets.quick.duration
            easing.type: ComponentMaterial3Anim.presets.quick.easing
        }
    }
    Behavior on scale {
        NumberAnimation {
            duration: ComponentMaterial3Anim.presets.micro.duration
            easing.type: ComponentMaterial3Anim.presets.micro.easing
        }
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Appearance.ui.popup.buttonLeftMargin
        anchors.rightMargin: Appearance.ui.popup.buttonRightMargin

        spacing: Appearance.space.normal

        Rectangle {
            Layout.preferredWidth: root.pcfg.buttonIconBox
            Layout.preferredHeight: root.pcfg.buttonIconBox
            radius: root.pcfg.buttonIconBoxRadius
            color: root.a(root.accentColor, root.active || root.hovered ? 0.24 : 0.14)
            Behavior on color {
                ColorAnimation {
                    duration: ComponentMaterial3Anim.presets.quick.duration
                    easing.type: ComponentMaterial3Anim.presets.quick.easing
                }
            }

            Text {
                anchors.centerIn: parent
                text: root.icon
                font.family: Appearance.materialIconFont
                font.pixelSize: root.pcfg.buttonIconSize
                color: root.accentColor
            }
        }

        Text {
            Layout.fillWidth: true

            text: root.text

            color: root.accentColor

            font.pixelSize: root.pcfg.buttonLabelSize
            font.weight: Font.Medium
            font.family: Appearance.fontFamily

            elide: Text.ElideRight
        }
    }

    MouseArea {
        id: press

        anchors.fill: parent

        hoverEnabled: true

        onEntered: root.hovered = true
        onExited: root.hovered = false

        onClicked: root.clicked()
    }
}
