import QtQuick 6.10
import QtQuick.Layouts 6.10
import "../../.."

Item {
    id: root

    property var colors: ServiceColors
    readonly property var cfg: Config
    property string icon: ""
    property string label: ""
    property string subLabel: ""
    property bool active: false
    property color activeColor: colors.primary
    property color textColor: colors.surfaceContent
    signal clicked

    Layout.fillWidth: true
    Layout.preferredHeight: Appearance.ui.controlCenter.toggleCardHeight

    scale: mouseArea.pressed ? 0.95 : 1.0
    transformOrigin: Item.Center

    Behavior on scale {
        NumberAnimation {
            duration: ComponentMaterial3Anim.presets.micro.duration
            easing.type: ComponentMaterial3Anim.presets.micro.easing
        }
    }

    Rectangle {
        id: bg
        anchors.fill: parent
        radius: Appearance.ui.controlCenter.cardRadius + Appearance.ui.controlCenter.cardRadiusOffset
        color: root.active ? Qt.rgba(root.activeColor.r, root.activeColor.g, root.activeColor.b, Appearance.stateOpacity.accentContainer) : Qt.rgba(root.textColor.r, root.textColor.g, root.textColor.b, Appearance.stateOpacity.indicator)

        Behavior on color {
            ColorAnimation {
                duration: ComponentMaterial3Anim.presets.emphasized.duration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: ComponentMaterial3Anim.presets.standard.curve
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: bg.radius
        color: root.textColor
        opacity: mouseArea.pressed ? Appearance.stateOpacity.pressed : mouseArea.containsMouse ? Appearance.stateOpacity.hover : 0.0
        Behavior on opacity {
            NumberAnimation {
                duration: ComponentMaterial3Anim.presets.quick.duration
                easing.type: ComponentMaterial3Anim.presets.quick.easing
            }
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        hoverEnabled: true
        onClicked: root.clicked()
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Appearance.ui.controlCenter.toggleMarginH
        anchors.rightMargin: Appearance.ui.controlCenter.toggleMarginH
        spacing: Appearance.space.relaxed

        Rectangle {
            id: iconContainer
            Layout.preferredWidth: Appearance.ui.controlCenter.toggleSize
            Layout.preferredHeight: Appearance.ui.controlCenter.toggleSize
            radius: root.active ? Appearance.ui.controlCenter.toggleRadius + 2 : Appearance.ui.controlCenter.toggleSize / 2
            color: root.active ? root.activeColor : Qt.rgba(root.textColor.r, root.textColor.g, root.textColor.b, Appearance.stateOpacity.hover)

            Behavior on radius {
                NumberAnimation {
                    duration: ComponentMaterial3Anim.presets.emphasized.duration
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: ComponentMaterial3Anim.presets.standard.curve
                }
            }
            Behavior on color {
                ColorAnimation {
                    duration: ComponentMaterial3Anim.presets.emphasized.duration
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: ComponentMaterial3Anim.presets.standard.curve
                }
            }

            Text {
                anchors.centerIn: parent
                text: root.icon
                font.family: Appearance.materialIconFont
                font.pixelSize: Appearance.ui.controlCenter.toggleIconSize + Appearance.ui.controlCenter.toggleIconExtra
                color: root.active ? Qt.rgba(root.colors.primaryContent.r, root.colors.primaryContent.g, root.colors.primaryContent.b, Appearance.stateOpacity.onSurfaceStrong) : root.textColor
                Behavior on color {
                    ColorAnimation {
                        duration: ComponentMaterial3Anim.presets.emphasized.duration
                        easing.type: ComponentMaterial3Anim.presets.emphasized.easing
                    }
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: Appearance.ui.controlCenter.statsSpacing

            Text {
                text: root.label
                font.family: Appearance.fontFamily
                font.pixelSize: Appearance.ui.controlCenter.toggleStatusSize
                font.weight: Font.DemiBold
                color: root.textColor
                elide: Text.ElideRight
                Layout.fillWidth: true
            }

            Text {
                text: root.subLabel
                font.family: Appearance.fontFamily
                font.pixelSize: Appearance.typography.bodySmall.size
                color: root.active ? Qt.rgba(root.textColor.r, root.textColor.g, root.textColor.b, Appearance.stateOpacity.onSurfaceStrong) : Qt.rgba(root.textColor.r, root.textColor.g, root.textColor.b, Appearance.stateOpacity.medium)
                elide: Text.ElideRight
                Layout.fillWidth: true
                Behavior on color {
                    ColorAnimation {
                        duration: ComponentMaterial3Anim.presets.emphasized.duration
                        easing.type: ComponentMaterial3Anim.presets.emphasized.easing
                    }
                }
            }
        }
    }
}
