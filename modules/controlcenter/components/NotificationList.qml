import QtQuick 6.10
import QtQuick.Layouts 6.10
import Quickshell
import "../../.."

Item {
    id: root

    readonly property var cfg: Config
    property var colors: ServiceColors
    readonly property var notifs: ServiceNotifs

    readonly property color surfaceContainerHigh: colors.surfaceContainerHigh
    readonly property color surfaceContainer: colors.surfaceContainer
    readonly property color surfaceVariantContent: colors.surfaceVariantContent
    readonly property color surfaceContent: colors.surfaceContent
    readonly property color primary: colors.primary

    Layout.fillWidth: true
    implicitHeight: Math.min(Math.max(notifListView.contentHeight + Appearance.ui.controlCenter.notificationEmptySize, 220), Appearance.ui.controlCenter.notificationMaxHeight)

    Rectangle {
        anchors.fill: parent
        radius: Appearance.ui.controlCenter.cardRadius + Appearance.ui.controlCenter.cardRadiusOffset
        color: root.surfaceContainer

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Appearance.space.relaxed
            spacing: Appearance.space.normal

            RowLayout {
                Layout.fillWidth: true
                Text {

                    text: `Notifications (${notifs.recentNotifications?.length ?? 0})`
                    font.family: Appearance.fontFamily
                    font.pixelSize: Appearance.typography.section.size
                    font.weight: Font.Bold
                    color: root.surfaceContent
                }
                Item {
                    Layout.fillWidth: true
                }

                Rectangle {
                    visible: (notifs.recentNotifications?.length ?? 0) > 0
                    width: clearAllText.implicitWidth + Appearance.ui.controlCenter.clearButtonWidthExtra
                    height: Appearance.ui.controlCenter.clearButtonHeight
                    radius: Appearance.ui.controlCenter.clearButtonRadius
                    color: clearAllMouse.pressed ? Qt.rgba(root.surfaceContent.r, root.surfaceContent.g, root.surfaceContent.b, Appearance.stateOpacity.pressed) : clearAllMouse.containsMouse ? Qt.rgba(root.surfaceContent.r, root.surfaceContent.g, root.surfaceContent.b, Appearance.stateOpacity.hover) : "transparent"
                    Behavior on color {
                        ColorAnimation {
                            duration: ComponentMaterial3Anim.presets.quick.duration
                            easing.type: ComponentMaterial3Anim.presets.quick.easing
                        }
                    }
                    scale: clearAllMouse.pressed ? 0.95 : 1.0
                    Behavior on scale {
                        NumberAnimation {
                            duration: ComponentMaterial3Anim.presets.micro.duration
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: ComponentMaterial3Anim.presets.emphasized.curve
                        }
                    }

                    Text {
                        id: clearAllText
                        anchors.centerIn: parent
                        text: "Clear All"
                        font.family: Appearance.fontFamily
                        font.pixelSize: Appearance.typography.bodySmall.size
                        font.weight: Font.Medium
                        color: root.surfaceVariantContent
                    }
                    MouseArea {
                        id: clearAllMouse
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        hoverEnabled: true
                        onClicked: notifs.clearAll()
                    }
                }
            }

            ListView {
                id: notifListView
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: Appearance.space.compact
                model: notifs.recentNotifications ?? []

                add: Transition {
                    NumberAnimation {
                        property: "opacity"
                        from: 0
                        to: 1
                        duration: ComponentMaterial3Anim.presets.emphasized.duration
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: ComponentMaterial3Anim.presets.spatial.curve
                    }
                    NumberAnimation {
                        property: "x"
                        from: 50
                        to: 0
                        duration: ComponentMaterial3Anim.presets.emphasized.duration
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: ComponentMaterial3Anim.presets.spatial.curve
                    }
                }

                remove: Transition {
                    NumberAnimation {
                        property: "opacity"
                        to: 0
                        duration: ComponentMaterial3Anim.presets.quick.duration
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: ComponentMaterial3Anim.presets.spatial.exitCurve
                    }
                    NumberAnimation {
                        property: "x"
                        to: 50
                        duration: ComponentMaterial3Anim.presets.quick.duration
                        easing.type: ComponentMaterial3Anim.presets.quick.easing
                        easing.bezierCurve: ComponentMaterial3Anim.presets.spatial.exitCurve
                    }
                }

                displaced: Transition {
                    NumberAnimation {
                        properties: "x,y"
                        duration: ComponentMaterial3Anim.presets.emphasized.duration
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: ComponentMaterial3Anim.presets.standard.curve
                    }
                }

                delegate: Rectangle {
                    id: notifDelegate
                    required property var modelData
                    property bool expanded: false

                    width: notifListView.width
                    height: cardContent.implicitHeight + Appearance.ui.controlCenter.notificationCardPadding
                    radius: Appearance.ui.controlCenter.sectionRadius
                    color: notifMouse.pressed ? Qt.rgba(root.surfaceContent.r, root.surfaceContent.g, root.surfaceContent.b, Appearance.stateOpacity.pressed) : notifMouse.containsMouse ? Qt.rgba(root.surfaceContent.r, root.surfaceContent.g, root.surfaceContent.b, Appearance.stateOpacity.hover) : root.surfaceContainerHigh
                    Behavior on color {
                        ColorAnimation {
                            duration: ComponentMaterial3Anim.presets.quick.duration
                            easing.type: ComponentMaterial3Anim.presets.quick.easing
                        }
                    }
                    Behavior on height {
                        NumberAnimation {
                            duration: ComponentMaterial3Anim.presets.quick.duration
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: ComponentMaterial3Anim.presets.standard.curve
                        }
                    }

                    MouseArea {
                        id: notifMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: notifDelegate.expanded = !notifDelegate.expanded
                    }

                    ComponentNotificationCard {
                        id: cardContent
                        anchors.fill: parent
                        anchors.margins: Appearance.ui.controlCenter.notificationItemMargin
                        notification: notifDelegate.modelData

                        showCloseButton: true
                        showTimestamp: true
                        showActions: notifDelegate.expanded
                        showBody: true
                        showAppIcon: false
                        bodyExpanded: notifDelegate.expanded
                        bodyMaxLines: notifDelegate.expanded ? 200 : 3
                    }
                }

                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: Appearance.space.normal
                    visible: (notifs.recentNotifications?.length ?? 0) === 0
                    opacity: visible ? 1 : 0
                    Behavior on opacity {
                        NumberAnimation {
                            duration: ComponentMaterial3Anim.presets.standard.duration
                            easing.type: ComponentMaterial3Anim.presets.standard.easing
                        }
                    }
                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: "󰂚"
                        font.family: Appearance.materialIconFont
                        font.pixelSize: Appearance.typography.emptyState.size
                        color: Qt.rgba(root.surfaceContent.r, root.surfaceContent.g, root.surfaceContent.b, Appearance.stateOpacity.divider)
                    }
                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: "No Notifications"
                        font.family: Appearance.fontFamily
                        font.pixelSize: Appearance.ui.controlCenter.mediaSubSize
                        font.weight: Font.Medium
                        color: Qt.rgba(root.surfaceContent.r, root.surfaceContent.g, root.surfaceContent.b, Appearance.stateOpacity.dim)
                    }
                }
            }
        }
    }
}
