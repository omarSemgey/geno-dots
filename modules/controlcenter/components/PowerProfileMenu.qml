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

    implicitHeight: expanded ? Appearance.ui.controlCenter.menuExpandedHeight : Appearance.ui.controlCenter.menuSelectorHeight

    Behavior on implicitHeight {
        NumberAnimation {
            duration: ComponentMaterial3Anim.presets.emphasized.duration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: ComponentMaterial3Anim.presets.emphasized.curve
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

        opacity: mouseArea.pressed ? Appearance.stateOpacity.pressed : mouseArea.containsMouse ? Appearance.stateOpacity.hover : 0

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

        hoverEnabled: true

        cursorShape: Qt.PointingHandCursor

        onClicked: {
            controlCenter.togglePowerProfileMenu();
        }
    }

    ColumnLayout {

        anchors.fill: parent

        anchors.leftMargin: Appearance.ui.controlCenter.menuMarginH
        anchors.rightMargin: Appearance.ui.controlCenter.menuMarginH
        anchors.topMargin: root.expanded ? Appearance.ui.controlCenter.menuMarginV : 0
        anchors.bottomMargin: root.expanded ? Appearance.ui.controlCenter.menuMarginV : 0

        spacing: root.expanded ? Appearance.ui.controlCenter.menuSpacing : 0

        RowLayout {

            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.alignment: Qt.AlignVCenter

            spacing: Appearance.ui.controlCenter.menuSelectorSpacing

            Rectangle {

                Layout.preferredWidth: Appearance.ui.controlCenter.menuSelectorSize
                Layout.preferredHeight: Appearance.ui.controlCenter.menuSelectorSize
                Layout.alignment: Qt.AlignVCenter

                radius: root.active ? Appearance.ui.controlCenter.menuSelectorActiveRadius : Appearance.ui.controlCenter.menuSelectorSize / 2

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
                        easing.type: ComponentMaterial3Anim.presets.emphasized.easing
                    }
                }

                Text {
                    anchors.centerIn: parent

                    text: root.icon

                    font.family: Appearance.materialIconFont

                    font.pixelSize: Appearance.ui.controlCenter.menuSelectorIconSize

                    color: root.active ? Qt.rgba(root.colors.primaryContent.r, root.colors.primaryContent.g, root.colors.primaryContent.b, Appearance.stateOpacity.onSurfaceStrong) : root.textColor
                }
            }

            ColumnLayout {

                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter

                spacing: Appearance.ui.controlCenter.menuSelectorTextSpacing

                Text {

                    Layout.fillWidth: true

                    text: root.label

                    font.family: Appearance.fontFamily

                    font.pixelSize: Appearance.ui.controlCenter.menuSelectorTitleSize

                    font.weight: Font.DemiBold

                    color: root.textColor

                    elide: Text.ElideRight

                    maximumLineCount: 1
                }

                Text {

                    Layout.fillWidth: true

                    text: root.subLabel

                    font.family: Appearance.fontFamily

                    font.pixelSize: Appearance.ui.controlCenter.menuSelectorSubtitleSize

                    color: root.active ? Qt.rgba(root.textColor.r, root.textColor.g, root.textColor.b, Appearance.stateOpacity.onSurfaceStrong) : Qt.rgba(root.textColor.r, root.textColor.g, root.textColor.b, Appearance.stateOpacity.medium)
                }
            }

            Text {

                Layout.alignment: Qt.AlignVCenter

                text: root.expanded ? "󰅀" : "󰅂"

                font.family: Appearance.materialIconFont

                font.pixelSize: Appearance.ui.controlCenter.menuSelectorChevronSize

                color: root.textColor
            }
        }

        Item {

            Layout.fillWidth: true

            implicitHeight: root.expanded ? optionsColumn.implicitHeight : 0

            clip: true

            Behavior on implicitHeight {
                NumberAnimation {
                    duration: ComponentMaterial3Anim.presets.emphasized.duration
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: ComponentMaterial3Anim.presets.emphasized.curve
                }
            }

            Column {
                id: optionsColumn

                width: parent.width

                spacing: Appearance.space.compact

                Repeater {

                    model: powerProfile.profiles

                    delegate: Rectangle {

                        width: optionsColumn.width

                        height: Appearance.ui.controlCenter.menuOptionHeight

                        radius: Appearance.shape.panel

                        color: index === root.currentProfile ? Qt.rgba(root.activeColor.r, root.activeColor.g, root.activeColor.b, Appearance.stateOpacity.selected) : "transparent"

                        RowLayout {

                            anchors.fill: parent

                            anchors.leftMargin: Appearance.ui.controlCenter.menuRowMarginH
                            anchors.rightMargin: Appearance.ui.controlCenter.menuRowMarginH

                            Text {

                                text: index === root.currentProfile ? "󰄬" : "󰄰"

                                font.family: Appearance.materialIconFont

                                font.pixelSize: Appearance.ui.controlCenter.menuOptionIconSize

                                color: root.activeColor
                            }

                            Text {

                                Layout.fillWidth: true

                                text: modelData

                                font.family: Appearance.fontFamily

                                font.pixelSize: Appearance.ui.controlCenter.menuOptionTextSize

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
