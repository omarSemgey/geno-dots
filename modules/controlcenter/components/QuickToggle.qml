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
    Layout.preferredHeight: cfg.ui.controlCenter.toggleCardHeight

    scale: mouseArea.pressed ? 0.95 : 1.0
    transformOrigin: Item.Center

    Behavior on scale {
        NumberAnimation {
            duration: ComponentMaterial3Anim.duration.slow
            easing.type: Easing.BezierSpline
            easing.bezierCurve: ComponentMaterial3Anim.curve.springGentle
        }
    }

    Rectangle {
        id: bg
        anchors.fill: parent
        radius: cfg.ui.controlCenter.cardRadius + cfg.ui.controlCenter.cardRadiusOffset
        color: root.active ? Qt.rgba(root.activeColor.r, root.activeColor.g, root.activeColor.b, cfg.stateOpacity.accentContainer) : Qt.rgba(root.textColor.r, root.textColor.g, root.textColor.b, cfg.stateOpacity.indicator)

        Behavior on color {
            ColorAnimation {
                duration: ComponentMaterial3Anim.duration.slow
                easing.type: Easing.BezierSpline
                easing.bezierCurve: ComponentMaterial3Anim.curve.standard
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: bg.radius
        color: root.textColor
        opacity: mouseArea.pressed ? cfg.stateOpacity.pressed : mouseArea.containsMouse ? cfg.stateOpacity.hover : 0.0
        Behavior on opacity {
            NumberAnimation {
                duration: ComponentMaterial3Anim.duration.fast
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
        anchors.leftMargin: cfg.ui.controlCenter.toggleMarginH
        anchors.rightMargin: cfg.ui.controlCenter.toggleMarginH
        spacing: cfg.spacing.lg

        Rectangle {
            id: iconContainer
            Layout.preferredWidth: cfg.ui.controlCenter.toggleSize
            Layout.preferredHeight: cfg.ui.controlCenter.toggleSize
            radius: root.active ? cfg.ui.controlCenter.toggleRadius + 2 : cfg.ui.controlCenter.toggleSize / 2
            color: root.active ? root.activeColor : Qt.rgba(root.textColor.r, root.textColor.g, root.textColor.b, cfg.stateOpacity.hover)

            Behavior on radius {
                NumberAnimation {
                    duration: ComponentMaterial3Anim.duration.gentle
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: ComponentMaterial3Anim.curve.standard
                }
            }
            Behavior on color {
                ColorAnimation {
                    duration: ComponentMaterial3Anim.duration.slow
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: ComponentMaterial3Anim.curve.standard
                }
            }

            Text {
                anchors.centerIn: parent
                text: root.icon
                font.family: cfg.appearance.materialIconFont
                font.pixelSize: cfg.ui.controlCenter.toggleIconSize + cfg.ui.controlCenter.toggleIconExtra
                color: root.active ? Qt.rgba(0, 0, 0, cfg.stateOpacity.onSurfaceStrong) : root.textColor
                Behavior on color {
                    ColorAnimation {
                        duration: ComponentMaterial3Anim.duration.slow
                    }
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: cfg.ui.controlCenter.statsSpacing

            Text {
                text: root.label
                font.family: cfg.fontFamily
                font.pixelSize: cfg.ui.controlCenter.toggleStatusSize
                font.weight: Font.DemiBold
                color: root.textColor
                elide: Text.ElideRight
                Layout.fillWidth: true
            }

            Text {
                text: root.subLabel
                font.family: cfg.fontFamily
                font.pixelSize: cfg.typography.bodySmall.size
                color: root.active ? Qt.rgba(root.textColor.r, root.textColor.g, root.textColor.b, cfg.stateOpacity.onSurfaceStrong) : Qt.rgba(root.textColor.r, root.textColor.g, root.textColor.b, cfg.stateOpacity.medium)
                elide: Text.ElideRight
                Layout.fillWidth: true
                Behavior on color {
                    ColorAnimation {
                        duration: ComponentMaterial3Anim.duration.slow
                    }
                }
            }
        }
    }
}
