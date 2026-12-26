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
    implicitHeight: Math.min(Math.max(notifListView.contentHeight + cfg.ui.controlCenter.notificationEmptySize, 220), cfg.ui.controlCenter.notificationMaxHeight)

    Rectangle {
        anchors.fill: parent
        radius: cfg.ui.controlCenter.cardRadius + cfg.ui.controlCenter.cardRadiusOffset
        color: root.surfaceContainer

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: cfg.spacing.lg
            spacing: cfg.spacing.md

            RowLayout {
                Layout.fillWidth: true
                Text {

                    text: `Notifications (${notifs.recentNotifications?.length ?? 0})`
                    font.family: cfg.fontFamily
                    font.pixelSize: cfg.typography.section.size
                    font.weight: Font.Bold
                    color: root.surfaceContent
                }
                Item {
                    Layout.fillWidth: true
                }

                Rectangle {
                    visible: (notifs.recentNotifications?.length ?? 0) > 0
                    width: clearAllText.implicitWidth + cfg.ui.controlCenter.clearButtonWidthExtra
                    height: cfg.ui.controlCenter.clearButtonHeight
                    radius: cfg.ui.controlCenter.clearButtonRadius
                    color: clearAllMouse.pressed ? Qt.rgba(root.surfaceContent.r, root.surfaceContent.g, root.surfaceContent.b, cfg.stateOpacity.pressed) : clearAllMouse.containsMouse ? Qt.rgba(root.surfaceContent.r, root.surfaceContent.g, root.surfaceContent.b, cfg.stateOpacity.hover) : "transparent"
                    Behavior on color {
                        ColorAnimation {
                            duration: ComponentMaterial3Anim.duration.fast
                        }
                    }
                    scale: clearAllMouse.pressed ? 0.95 : 1.0
                    Behavior on scale {
                        NumberAnimation {
                            duration: ComponentMaterial3Anim.duration.quick
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: ComponentMaterial3Anim.curve.springGentle
                        }
                    }

                    Text {
                        id: clearAllText
                        anchors.centerIn: parent
                        text: "Clear All"
                        font.family: cfg.fontFamily
                        font.pixelSize: cfg.typography.bodySmall.size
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
                spacing: cfg.spacing.small
                model: notifs.recentNotifications ?? []

                add: Transition {
                    NumberAnimation {
                        property: "opacity"
                        from: 0
                        to: 1
                        duration: ComponentMaterial3Anim.duration.gentle
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: ComponentMaterial3Anim.curve.emphasizedDecel
                    }
                    NumberAnimation {
                        property: "x"
                        from: 50
                        to: 0
                        duration: ComponentMaterial3Anim.duration.gentle
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: ComponentMaterial3Anim.curve.emphasizedDecel
                    }
                }

                remove: Transition {
                    NumberAnimation {
                        property: "opacity"
                        to: 0
                        duration: ComponentMaterial3Anim.duration.fast
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: ComponentMaterial3Anim.curve.emphasizedAccel
                    }
                    NumberAnimation {
                        property: "x"
                        to: 50
                        duration: ComponentMaterial3Anim.duration.fast
                        easing.bezierCurve: ComponentMaterial3Anim.curve.emphasizedAccel
                    }
                }

                displaced: Transition {
                    NumberAnimation {
                        properties: "x,y"
                        duration: ComponentMaterial3Anim.duration.slow
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: ComponentMaterial3Anim.curve.standard
                    }
                }

                delegate: Rectangle {
                    id: notifDelegate
                    required property var modelData
                    property bool expanded: false

                    width: notifListView.width
                    height: cardContent.implicitHeight + cfg.ui.controlCenter.notificationCardPadding
                    radius: cfg.ui.controlCenter.sectionRadius
                    color: notifMouse.pressed ? Qt.rgba(root.surfaceContent.r, root.surfaceContent.g, root.surfaceContent.b, cfg.stateOpacity.pressed) : notifMouse.containsMouse ? Qt.rgba(root.surfaceContent.r, root.surfaceContent.g, root.surfaceContent.b, cfg.stateOpacity.hover) : root.surfaceContainerHigh
                    Behavior on color {
                        ColorAnimation {
                            duration: ComponentMaterial3Anim.duration.fast
                        }
                    }
                    Behavior on height {
                        NumberAnimation {
                            duration: ComponentMaterial3Anim.duration.fast
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: ComponentMaterial3Anim.curve.standard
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
                        anchors.margins: cfg.ui.controlCenter.notificationItemMargin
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
                    spacing: cfg.spacing.md
                    visible: (notifs.recentNotifications?.length ?? 0) === 0
                    opacity: visible ? 1 : 0
                    Behavior on opacity {
                        NumberAnimation {
                            duration: ComponentMaterial3Anim.duration.standard
                        }
                    }
                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: "󰂚"
                        font.family: cfg.appearance.materialIconFont
                        font.pixelSize: cfg.typography.emptyState.size
                        color: Qt.rgba(root.surfaceContent.r, root.surfaceContent.g, root.surfaceContent.b, cfg.stateOpacity.divider)
                    }
                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: "No Notifications"
                        font.family: cfg.fontFamily
                        font.pixelSize: cfg.ui.controlCenter.mediaSubSize
                        font.weight: Font.Medium
                        color: Qt.rgba(root.surfaceContent.r, root.surfaceContent.g, root.surfaceContent.b, cfg.stateOpacity.dim)
                    }
                }
            }
        }
    }
}
