import QtQuick 6.10
import QtQuick.Layouts 6.10

import "../.."

Rectangle {
    id: root

    property var colors: ServiceColors
    readonly property var cfg: Config
    readonly property var pcfg: cfg.ui.popup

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

    color: active ? a(accentColor, cfg.stateOpacity.pressedStrong) : hovered ? a(accentColor, cfg.stateOpacity.selectedSoft) : a(colors.surfaceContainerHigh, cfg.stateOpacity.focusRing)

    border.width: 1

    border.color: a(accentColor, active ? 0.5 : hovered ? 0.35 : 0.22)

    scale: press.pressed ? 0.985 : 1

    Behavior on color {
        ColorAnimation {
            duration: ComponentMaterial3Anim.duration.fast
        }
    }
    Behavior on border.color {
        ColorAnimation {
            duration: ComponentMaterial3Anim.duration.fast
        }
    }
    Behavior on scale {
        NumberAnimation {
            duration: ComponentMaterial3Anim.duration.quick
        }
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: cfg.ui.popup.buttonLeftMargin
        anchors.rightMargin: cfg.ui.popup.buttonRightMargin

        spacing: cfg.spacing.medium

        Rectangle {
            Layout.preferredWidth: root.pcfg.buttonIconBox
            Layout.preferredHeight: root.pcfg.buttonIconBox
            radius: root.pcfg.buttonIconBoxRadius
            color: root.a(root.accentColor, root.active || root.hovered ? 0.24 : 0.14)
            Behavior on color {
                ColorAnimation {
                    duration: ComponentMaterial3Anim.duration.fast
                }
            }

            Text {
                anchors.centerIn: parent
                text: root.icon
                font.family: root.cfg.appearance.materialIconFont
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
            font.family: root.cfg.fontFamily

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
