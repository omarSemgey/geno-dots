import QtQuick 6.10
import QtQuick.Layouts 6.10
import Quickshell
import "../../.."

Item {
    id: root

    implicitWidth: batteryContainer.width
    implicitHeight: bcfg.barHeight

    readonly property var cfg: Config
    readonly property var bcfg: cfg.bar.battery
    readonly property var battery: ServiceBattery
    property var colors: ServiceColors

    Connections {
        target: battery
        function onPluggedIn() {
            liquidFillAnim.restart();
        }
    }

    readonly property color chargingColor: colors.tertiary
    readonly property color liquidColor: Qt.lighter(colors.tertiary, bcfg.liquidLighten)

    // Charging always uses the current theme's accent color, including after
    // the plug-in pill collapses. A dim surface color here looked black.
    readonly property color compactBatteryColor: {
        if (battery.isLow && !battery.isPluggedIn)
            return colors.error;

        if (battery.isPluggedIn && battery.batteryLevel > battery.fullThreshold)
            return colors.primary;

        if (battery.isPluggedIn)
            return colors.tertiary;

        return Qt.rgba(colors.surfaceContent.r, colors.surfaceContent.g, colors.surfaceContent.b, battery.batteryLevel >= battery.mediumThreshold ? cfg.stateOpacity.subtle : cfg.stateOpacity.soft);
    }

    Item {
        id: batteryContainer
        anchors.centerIn: parent
        width: battery.showExpandedMode ? expandedPill.width : normalBattery.width
        height: bcfg.barHeight

        Behavior on width {
            NumberAnimation {
                duration: ComponentMaterial3Anim.duration.long
                easing.type: ComponentMaterial3Anim.easing.outBack
                easing.overshoot: 1.1
            }
        }

        Row {
            id: normalBattery
            anchors.centerIn: parent
            spacing: cfg.spacing.tiny
            visible: !battery.showExpandedMode
            opacity: battery.showExpandedMode ? 0 : 1

            Behavior on opacity {
                NumberAnimation {
                    duration: ComponentMaterial3Anim.duration.standard
                }
            }

            Item {
                width: bcfg.bodyWidth
                height: bcfg.bodyHeight
                anchors.verticalCenter: parent.verticalCenter

                Rectangle {
                    id: batteryBody
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    width: bcfg.fillWidth
                    height: bcfg.fillHeight
                    radius: bcfg.cornerRadius - 1
                    color: "transparent"
                    border.width: bcfg.outlineWidth
                    border.color: compactBatteryColor

                    Behavior on border.color {
                        ColorAnimation {
                            duration: ComponentMaterial3Anim.duration.smooth
                        }
                    }

                    Rectangle {
                        id: fillRect
                        anchors.left: parent.left
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        anchors.margins: bcfg.fillMargin
                        width: Math.max(0, (parent.width - 5) * battery.percentage)
                        radius: bcfg.capsuleRadius - 0.5
                        color: compactBatteryColor

                        Behavior on width {
                            NumberAnimation {
                                duration: ComponentMaterial3Anim.duration.extended
                                easing.type: ComponentMaterial3Anim.easing.standard
                            }
                        }

                        Rectangle {
                            id: chargeShimmer
                            visible: battery.isCharging && !battery.isFullyCharged && !battery.showExpandedMode
                            anchors.fill: parent
                            radius: parent.radius
                            color: Qt.rgba(1, 1, 1, cfg.stateOpacity.tile)
                            opacity: 0

                            property real shimmerPos: 0
                            x: (parent.width + width) * shimmerPos - width

                            SequentialAnimation on shimmerPos {
                                running: battery.isCharging && !battery.isFullyCharged && !battery.showExpandedMode
                                loops: Animation.Infinite
                                NumberAnimation {
                                    from: -0.3
                                    to: 1.3
                                    duration: ComponentMaterial3Anim.duration.epic + 300
                                    easing.type: ComponentMaterial3Anim.easing.inOutSine
                                }
                                PauseAnimation {
                                    duration: ComponentMaterial3Anim.duration.extended
                                }
                            }

                            SequentialAnimation on opacity {
                                running: battery.isCharging && !battery.isFullyCharged && !battery.showExpandedMode
                                loops: Animation.Infinite
                                NumberAnimation {
                                    from: 0.04
                                    to: 0.16
                                    duration: ComponentMaterial3Anim.duration.xxl
                                    easing.type: ComponentMaterial3Anim.easing.inOutSine
                                }
                                NumberAnimation {
                                    from: 0.16
                                    to: 0.04
                                    duration: ComponentMaterial3Anim.duration.xxl
                                    easing.type: ComponentMaterial3Anim.easing.inOutSine
                                }
                            }
                        }
                    }
                }

                Rectangle {
                    anchors.left: batteryBody.right
                    anchors.leftMargin: bcfg.plugMargin
                    anchors.verticalCenter: parent.verticalCenter
                    width: bcfg.boltWidth
                    height: bcfg.boltHeight
                    radius: bcfg.boltRadius
                    color: compactBatteryColor

                    Behavior on color {
                        ColorAnimation {
                            duration: ComponentMaterial3Anim.duration.smooth
                        }
                    }
                }

                Text {
                    visible: battery.isPluggedIn && !battery.showExpandedMode
                    anchors.centerIn: batteryBody
                    text: "󱐋"
                    font.family: cfg.appearance.materialIconFont
                    font.pixelSize: bcfg.plugIconSize
                    color: colors.primaryContent
                    opacity: cfg.stateOpacity.onSurfaceStrong

                    SequentialAnimation on scale {
                        running: battery.isCharging && !battery.isFullyCharged && !battery.showExpandedMode
                        loops: Animation.Infinite
                        NumberAnimation {
                            to: 1.2
                            duration: ComponentMaterial3Anim.duration.extended
                            easing.type: ComponentMaterial3Anim.easing.standard
                        }
                        NumberAnimation {
                            to: 1.0
                            duration: ComponentMaterial3Anim.duration.extended
                            easing.type: ComponentMaterial3Anim.easing.inCubic
                        }
                    }
                }
            }

            Text {
                visible: !battery.hidePercentage
                anchors.verticalCenter: parent.verticalCenter
                text: battery.batteryLevel + "%"
                font.family: cfg.fontFamily
                font.pixelSize: cfg.bar.indicators.smallValueSize
                font.weight: (battery.isWarning || battery.isLow) ? Font.Bold : Font.Medium
                color: compactBatteryColor

                Behavior on color {
                    ColorAnimation {
                        duration: ComponentMaterial3Anim.duration.smooth
                    }
                }

                SequentialAnimation on opacity {
                    running: battery.isCritical
                    loops: Animation.Infinite
                    NumberAnimation {
                        to: 1.0
                        duration: bcfg.lowPulseDuration / 3
                    }
                    NumberAnimation {
                        to: 0.3
                        duration: bcfg.lowPulseDuration / 3
                    }
                }
            }
        }

        Rectangle {
            id: expandedPill
            anchors.centerIn: parent
            width: bcfg.minPillWidth + 7
            height: bcfg.pillHeight + 4
            radius: bcfg.pillRadius + 5
            visible: battery.showExpandedMode
            opacity: battery.showExpandedMode ? 1 : 0
            color: colors.surfaceDim
            border.width: bcfg.outlineWidth
            border.color: chargingColor

            Behavior on opacity {
                NumberAnimation {
                    duration: ComponentMaterial3Anim.duration.slow
                }
            }

            Rectangle {
                id: liquidFillBg
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                anchors.margins: bcfg.boltMargin
                width: 0
                radius: parent.radius - 2
                color: chargingColor

                SequentialAnimation {
                    id: liquidFillAnim

                    NumberAnimation {
                        target: liquidFillBg
                        property: "width"
                        from: 0
                        to: (expandedPill.width - 4) * battery.percentage
                        duration: bcfg.chargingPulseDuration - 500
                        easing.type: ComponentMaterial3Anim.easing.standard
                    }
                }

                Rectangle {
                    id: liquidShimmer
                    anchors.fill: parent
                    radius: parent.radius
                    color: Qt.rgba(1, 1, 1, cfg.stateOpacity.divider)
                    opacity: 0

                    property real shimmerX: 0
                    x: (parent.width + width) * shimmerX - width

                    SequentialAnimation on shimmerX {
                        running: battery.showExpandedMode
                        loops: Animation.Infinite
                        NumberAnimation {
                            from: -0.2
                            to: 1.2
                            duration: ComponentMaterial3Anim.duration.epic + 100
                        }
                        PauseAnimation {
                            duration: ComponentMaterial3Anim.duration.xxl - 100
                        }
                    }

                    SequentialAnimation on opacity {
                        running: battery.showExpandedMode
                        loops: Animation.Infinite
                        NumberAnimation {
                            from: 0.03
                            to: 0.14
                            duration: ComponentMaterial3Anim.duration.xxl - 100
                            easing.type: ComponentMaterial3Anim.easing.inOutSine
                        }
                        NumberAnimation {
                            from: 0.14
                            to: 0.03
                            duration: ComponentMaterial3Anim.duration.xxl - 100
                            easing.type: ComponentMaterial3Anim.easing.inOutSine
                        }
                    }
                }
            }

            Text {
                anchors.centerIn: parent
                text: battery.batteryLevel + "%"
                font.family: cfg.fontFamily
                font.pixelSize: cfg.bar.indicators.smallValueSize
                font.weight: Font.Bold
                color: colors.surfaceContent
            }
        }
    }
}
