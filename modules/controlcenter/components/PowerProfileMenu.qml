import QtQuick 6.10
import QtQuick.Layouts 6.10
import "../../.."

Item {
    id: root

    property var colors: ServiceColors
    readonly property var cfg: Config
    readonly property var powerProfile: ServicePowerProfile
    readonly property var controlCenter: ServiceControlCenter

    property string icon: "󰓅"
    property string label: "Power Profile"

    property bool active: expanded
    readonly property bool expanded: controlCenter.powerProfileMenuExpanded

    property color activeColor: colors.primary
    property color textColor: colors.surfaceContent

    readonly property string subLabel: powerProfile.currentProfile

    readonly property int currentProfile: powerProfile.currentProfileIndex

    Layout.fillWidth: true

    implicitHeight: expanded ? cfg.ui.controlCenter.menuExpandedHeight : cfg.ui.controlCenter.menuSelectorHeight

    Behavior on implicitHeight {
        NumberAnimation {
            duration: ComponentMaterial3Anim.duration.slow
            easing.type: Easing.BezierSpline
            easing.bezierCurve: ComponentMaterial3Anim.curve.emphasized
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

        opacity: mouseArea.pressed ? cfg.stateOpacity.pressed : mouseArea.containsMouse ? cfg.stateOpacity.hover : 0

        Behavior on opacity {
            NumberAnimation {
                duration: ComponentMaterial3Anim.duration.fast
            }
        }
    }

    MouseArea {
        id: mouseArea

        anchors.fill: parent

        hoverEnabled: true

        cursorShape: Qt.PointingHandCursor

        onClicked: {
            controlCenter.togglePowerProfileMenu();
        }
    }

    ColumnLayout {

        anchors.fill: parent

        anchors.leftMargin: cfg.ui.controlCenter.menuMarginH
        anchors.rightMargin: cfg.ui.controlCenter.menuMarginH
        anchors.topMargin: root.expanded ? cfg.ui.controlCenter.menuMarginV : 0
        anchors.bottomMargin: root.expanded ? cfg.ui.controlCenter.menuMarginV : 0

        spacing: root.expanded ? cfg.ui.controlCenter.menuSpacing : 0

        RowLayout {

            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.alignment: Qt.AlignVCenter

            spacing: cfg.ui.controlCenter.menuSelectorSpacing

            Rectangle {

                Layout.preferredWidth: cfg.ui.controlCenter.menuSelectorSize
                Layout.preferredHeight: cfg.ui.controlCenter.menuSelectorSize
                Layout.alignment: Qt.AlignVCenter

                radius: root.active ? cfg.ui.controlCenter.menuSelectorActiveRadius : cfg.ui.controlCenter.menuSelectorSize / 2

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
                    }
                }

                Text {
                    anchors.centerIn: parent

                    text: root.icon

                    font.family: cfg.appearance.materialIconFont

                    font.pixelSize: cfg.ui.controlCenter.menuSelectorIconSize

                    color: root.active ? Qt.rgba(0, 0, 0, cfg.stateOpacity.onSurfaceStrong) : root.textColor
                }
            }

            ColumnLayout {

                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter

                spacing: cfg.ui.controlCenter.menuSelectorTextSpacing

                Text {

                    Layout.fillWidth: true

                    text: root.label

                    font.family: cfg.fontFamily

                    font.pixelSize: cfg.ui.controlCenter.menuSelectorTitleSize

                    font.weight: Font.DemiBold

                    color: root.textColor

                    elide: Text.ElideRight

                    maximumLineCount: 1
                }

                Text {

                    Layout.fillWidth: true

                    text: root.subLabel

                    font.family: cfg.fontFamily

                    font.pixelSize: cfg.ui.controlCenter.menuSelectorSubtitleSize

                    color: root.active ? Qt.rgba(root.textColor.r, root.textColor.g, root.textColor.b, cfg.stateOpacity.onSurfaceStrong) : Qt.rgba(root.textColor.r, root.textColor.g, root.textColor.b, cfg.stateOpacity.medium)
                }
            }

            Text {

                Layout.alignment: Qt.AlignVCenter

                text: root.expanded ? "󰅀" : "󰅂"

                font.family: cfg.appearance.materialIconFont

                font.pixelSize: cfg.ui.controlCenter.menuSelectorChevronSize

                color: root.textColor
            }
        }

        Item {

            Layout.fillWidth: true

            implicitHeight: root.expanded ? optionsColumn.implicitHeight : 0

            clip: true

            Behavior on implicitHeight {
                NumberAnimation {
                    duration: ComponentMaterial3Anim.duration.slow
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: ComponentMaterial3Anim.curve.emphasized
                }
            }

            Column {
                id: optionsColumn

                width: parent.width

                spacing: cfg.spacing.small

                Repeater {

                    model: powerProfile.profiles

                    delegate: Rectangle {

                        width: optionsColumn.width

                        height: cfg.ui.controlCenter.menuOptionHeight

                        radius: cfg.radius.l

                        color: index === root.currentProfile ? Qt.rgba(root.activeColor.r, root.activeColor.g, root.activeColor.b, cfg.stateOpacity.selected) : "transparent"

                        RowLayout {

                            anchors.fill: parent

                            anchors.leftMargin: cfg.ui.controlCenter.menuRowMarginH
                            anchors.rightMargin: cfg.ui.controlCenter.menuRowMarginH

                            Text {

                                text: index === root.currentProfile ? "󰄬" : "󰄰"

                                font.family: cfg.appearance.materialIconFont

                                font.pixelSize: cfg.ui.controlCenter.menuOptionIconSize

                                color: root.activeColor
                            }

                            Text {

                                Layout.fillWidth: true

                                text: modelData

                                font.family: cfg.fontFamily

                                font.pixelSize: cfg.ui.controlCenter.menuOptionTextSize

                                color: root.textColor
                            }
                        }

                        MouseArea {

                            anchors.fill: parent

                            onClicked: {
                                root.powerProfile.setProfile(modelData);

                                controlCenter.closePowerProfileMenu();
                            }
                        }
                    }
                }
            }
        }
    }
}
