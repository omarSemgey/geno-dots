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

        return Qt.rgba(colors.surfaceContent.r, colors.surfaceContent.g, colors.surfaceContent.b, battery.batteryLevel >= battery.mediumThreshold ? Appearance.stateOpacity.subtle : Appearance.stateOpacity.soft);
    }

    Item {
        id: batteryContainer
        anchors.centerIn: parent
        width: battery.showExpandedMode ? expandedPill.width : normalBattery.width
        height: bcfg.barHeight

        Behavior on width {
            NumberAnimation {
                duration: ComponentMaterial3Anim.presets.emphasized.duration
                easing.type: ComponentMaterial3Anim.presets.emphasized.easing
                easing.overshoot: 1.1
            }
        }

        Row {
            id: normalBattery
            anchors.centerIn: parent
            spacing: Appearance.space.tiny
            visible: !battery.showExpandedMode
            opacity: battery.showExpandedMode ? 0 : 1

            Behavior on opacity {
                NumberAnimation {
                    duration: ComponentMaterial3Anim.presets.standard.duration
                    easing.type: ComponentMaterial3Anim.presets.standard.easing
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
                            duration: ComponentMaterial3Anim.presets.crossfade.duration
                            easing.type: ComponentMaterial3Anim.presets.crossfade.easing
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
                                duration: ComponentMaterial3Anim.presets.spatial.duration
                                easing.type: ComponentMaterial3Anim.presets.standard.easing
                            }
                        }

                        Rectangle {
                            id: chargeShimmer
                            visible: battery.isCharging && !battery.isFullyCharged && !battery.showExpandedMode
                            anchors.fill: parent
                            radius: parent.radius
                            color: Qt.rgba(colors.surfaceContent.r, colors.surfaceContent.g, colors.surfaceContent.b, Appearance.stateOpacity.tile)
                            opacity: 0

                            property real shimmerPos: 0
                            x: (parent.width + width) * shimmerPos - width

                            SequentialAnimation on shimmerPos {
                                running: ComponentMaterial3Anim.enabled && battery.isCharging && !battery.isFullyCharged && !battery.showExpandedMode
                                loops: Animation.Infinite
                                NumberAnimation {
                                    from: -0.3
                                    to: 1.3
                                    duration: ComponentMaterial3Anim.presets.continuous.duration * 1.2
                                    easing.type: ComponentMaterial3Anim.presets.continuous.easing
                                }
                                PauseAnimation {
                                    duration: ComponentMaterial3Anim.presets.spatial.duration
                                }
                            }

                            SequentialAnimation on opacity {
                                running: ComponentMaterial3Anim.enabled && battery.isCharging && !battery.isFullyCharged && !battery.showExpandedMode
                                loops: Animation.Infinite
                                NumberAnimation {
                                    from: 0.04
                                    to: 0.16
                                    duration: ComponentMaterial3Anim.presets.continuous.duration * 0.6
                                    easing.type: ComponentMaterial3Anim.presets.continuous.easing
                                }
                                NumberAnimation {
                                    from: 0.16
                                    to: 0.04
                                    duration: ComponentMaterial3Anim.presets.continuous.duration * 0.6
                                    easing.type: ComponentMaterial3Anim.presets.continuous.easing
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
                            duration: ComponentMaterial3Anim.presets.crossfade.duration
                            easing.type: ComponentMaterial3Anim.presets.crossfade.easing
                        }
                    }
                }

                Text {
                    visible: battery.isPluggedIn && !battery.showExpandedMode
                    anchors.centerIn: batteryBody
                    text: "󱐋"
                    font.family: Appearance.materialIconFont
                    font.pixelSize: bcfg.plugIconSize
                    color: colors.primaryContent
                    opacity: Appearance.stateOpacity.onSurfaceStrong

                    SequentialAnimation on scale {
                        running: ComponentMaterial3Anim.enabled && battery.isCharging && !battery.isFullyCharged && !battery.showExpandedMode
                        loops: Animation.Infinite
                        NumberAnimation {
                            to: 1.2
                            duration: ComponentMaterial3Anim.presets.spatial.duration
                            easing.type: ComponentMaterial3Anim.presets.standard.easing
                        }
                        NumberAnimation {
                            to: 1.0
                            duration: ComponentMaterial3Anim.presets.spatial.duration
                            easing.type: ComponentMaterial3Anim.presets.spatial.exitEasing
                        }
                    }
                }
            }

            Text {
                visible: !battery.hidePercentage
                anchors.verticalCenter: parent.verticalCenter
                text: battery.batteryLevel + "%"
                font.family: Appearance.fontFamily
                font.pixelSize: cfg.bar.indicators.smallValueSize
                font.weight: (battery.isWarning || battery.isLow) ? Font.Bold : Font.Medium
                color: compactBatteryColor

                Behavior on color {
                    ColorAnimation {
                        duration: ComponentMaterial3Anim.presets.crossfade.duration
                        easing.type: ComponentMaterial3Anim.presets.crossfade.easing
                    }
                }

                SequentialAnimation on opacity {
                    running: ComponentMaterial3Anim.enabled && battery.isCritical
                    loops: Animation.Infinite
                    NumberAnimation {
                        to: 1.0
                        duration: ComponentMaterial3Anim.feature.batteryLowPulse / 3
                        easing.type: ComponentMaterial3Anim.presets.continuous.easing
                    }
                    NumberAnimation {
                        to: 0.3
                        duration: ComponentMaterial3Anim.feature.batteryLowPulse / 3
                        easing.type: ComponentMaterial3Anim.presets.continuous.easing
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
                    duration: ComponentMaterial3Anim.presets.emphasized.duration
                    easing.type: ComponentMaterial3Anim.presets.emphasized.easing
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
                        duration: Math.max(0, ComponentMaterial3Anim.feature.batteryChargingPulse - 500)
                        easing.type: ComponentMaterial3Anim.presets.standard.easing
                    }
                }

                Rectangle {
                    id: liquidShimmer
                    anchors.fill: parent
                    radius: parent.radius
                    color: Qt.rgba(colors.surfaceContent.r, colors.surfaceContent.g, colors.surfaceContent.b, Appearance.stateOpacity.divider)
                    opacity: 0

                    property real shimmerX: 0
                    x: (parent.width + width) * shimmerX - width

                    SequentialAnimation on shimmerX {
                        running: ComponentMaterial3Anim.enabled && battery.showExpandedMode
                        loops: Animation.Infinite
                        NumberAnimation {
                            from: -0.2
                            to: 1.2
                            duration: ComponentMaterial3Anim.presets.ambient.duration + 100
                            easing.type: ComponentMaterial3Anim.presets.ambient.easing
                        }
                        PauseAnimation {
                            duration: ComponentMaterial3Anim.presets.continuous.duration * 0.5
                        }
                    }

                    SequentialAnimation on opacity {
                        running: ComponentMaterial3Anim.enabled && battery.showExpandedMode
                        loops: Animation.Infinite
                        NumberAnimation {
                            from: 0.03
                            to: 0.14
                            duration: ComponentMaterial3Anim.presets.continuous.duration * 0.5
                            easing.type: ComponentMaterial3Anim.presets.continuous.easing
                        }
                        NumberAnimation {
                            from: 0.14
                            to: 0.03
                            duration: ComponentMaterial3Anim.presets.continuous.duration * 0.5
                            easing.type: ComponentMaterial3Anim.presets.continuous.easing
                        }
                    }
                }
            }

            Text {
                anchors.centerIn: parent
                text: battery.batteryLevel + "%"
                font.family: Appearance.fontFamily
                font.pixelSize: cfg.bar.indicators.smallValueSize
                font.weight: Font.Bold
                color: colors.surfaceContent
            }
        }
    }
}
