import QtQuick 6.10
import QtQuick.Layouts 6.10
import Quickshell.Widgets
import "../.."

Item {
    id: root

    property var cfg: Config
    property var ccfg: Appearance.ui.controlCenter
    property var colors: ServiceColors
    property var network: ServiceNetwork
    property var brightness: ServiceBrightness
    property var notifs: ServiceNotifs
    property var recorder: ServiceScreenRecorder
    property var clock: ServiceTime
    property var vpn: ServiceVpn
    property var controlCenterService: ServiceControlCenter

    property bool shouldShow: controlCenterService.visible
    property var targetScreen: ServiceScreens.focusedScreen

    function resetMenus() {
        root.controlCenterService.closeMenus();
    }

    readonly property color surface: colors.surface
    readonly property color primary: colors.primary
    readonly property color secondary: colors.secondary
    readonly property color surfaceContent: colors.surfaceContent
    readonly property color surfaceVariantContent: colors.surfaceVariantContent

    readonly property real contentOpacity: panelContent.opacity

    FocusScope {
        id: panelContent
        anchors.fill: parent
        transformOrigin: Item.TopRight
        scale: root.shouldShow ? 1.0 : root.ccfg.hideScale - 0.2
        opacity: root.shouldShow ? 1.0 : 0.0
        focus: true
        Keys.onEscapePressed: root.controlCenterService.toggle()

        MouseArea {
            anchors.fill: parent
            z: -1
            onClicked: root.controlCenterService.toggle()
        }

        Behavior on scale {
            NumberAnimation {
                duration: ComponentMaterial3Anim.feature.controlCenter + 70
                easing.type: Easing.BezierSpline
                easing.bezierCurve: ComponentMaterial3Anim.presets.emphasized.curve
            }
        }
        Behavior on opacity {
            NumberAnimation {
                duration: ComponentMaterial3Anim.presets.standard.duration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: ComponentMaterial3Anim.presets.standard.curve
            }
        }

        ComponentAuroraSurface {
            id: panel
            anchors.fill: parent
            radius: root.ccfg.cornerRadius + root.ccfg.cardRadiusOffsetMedium
            color: root.surface
            strokeColor: Qt.rgba(colors.outlineVariant.r, colors.outlineVariant.g, colors.outlineVariant.b, Appearance.stateOpacity.onSurfaceStrong)
            borderWidth: Appearance.ui.popup.borderWidth
            clipContent: true
            elevation: 1

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: root.ccfg.padding + root.ccfg.contentMarginExtra
                spacing: root.ccfg.spacing + root.ccfg.contentSpacingExtra

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Appearance.space.relaxed

                    ComponentAuroraSurface {
                        Layout.fillWidth: true
                        Layout.preferredHeight: root.ccfg.headerCardHeight
                        radius: root.ccfg.cardRadius + root.ccfg.cardRadiusOffsetMedium
                        color: Qt.rgba(root.primary.r, root.primary.g, root.primary.b, Appearance.stateOpacity.divider)
                        strokeColor: Qt.rgba(root.primary.r, root.primary.g, root.primary.b, Appearance.stateOpacity.accentContainer)
                        borderWidth: 1
                        elevation: 1

                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: Appearance.space.relaxed
                            spacing: Appearance.space.relaxed

                            ClippingWrapperRectangle {
                                Layout.preferredWidth: root.ccfg.headerAvatarLarge
                                Layout.preferredHeight: root.ccfg.headerAvatarLarge
                                radius: root.ccfg.headerAvatarLargeRadius
                                color: root.primary

                                AnimatedImage {
                                    anchors.fill: parent
                                    source: "file://" + root.cfg.paths.profileImage
                                    fillMode: Image.PreserveAspectCrop
                                    smooth: true
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: Appearance.space.tiny

                                RowLayout {
                                    Layout.fillWidth: true

                                    Text {
                                        Layout.fillWidth: true
                                        text: root.ccfg.profileName
                                        font.family: Appearance.fontFamily
                                        font.pixelSize: root.ccfg.headerTimeSize
                                        font.weight: Font.DemiBold
                                        color: root.primary
                                    }

                                    Row {
                                        spacing: root.ccfg.statsSpacing

                                        Text {
                                            text: clock.format("h")
                                            font.family: Appearance.fontFamily
                                            font.pixelSize: root.ccfg.headerSubNameSize
                                            font.weight: Font.Black
                                            color: root.primary
                                        }

                                        Text {
                                            id: profileColon
                                            text: ":"
                                            font.family: Appearance.fontFamily
                                            font.pixelSize: root.ccfg.headerSubNameSize
                                            font.weight: Font.Black
                                            color: root.primary
                                            opacity: clock.colonVisible ? 1.0 : Appearance.stateOpacity.dim
                                        }

                                        Text {
                                            text: clock.format("mm")
                                            font.family: Appearance.fontFamily
                                            font.pixelSize: root.ccfg.headerSubNameSize
                                            font.weight: Font.Black
                                            color: root.primary
                                        }
                                    }
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: Appearance.space.compact

                                    Text {
                                        Layout.fillWidth: true
                                        text: root.ccfg.profileQuote
                                        font.family: Appearance.fontFamily
                                        font.pixelSize: root.ccfg.headerDateSize + root.ccfg.headerDateExtra
                                        color: root.surfaceVariantContent
                                        opacity: Appearance.stateOpacity.borderFocus
                                        wrapMode: Text.WordWrap
                                    }

                                    Rectangle {
                                        Layout.preferredWidth: root.ccfg.sleepButtonSize
                                        Layout.preferredHeight: root.ccfg.sleepButtonSize
                                        radius: root.ccfg.sleepButtonRadius
                                        color: Qt.rgba(root.primary.r, root.primary.g, root.primary.b, sleepMouse.containsMouse ? Appearance.stateOpacity.shadowStrong : Appearance.stateOpacity.tile)

                                        Behavior on color {
                                            ColorAnimation {
                                                duration: ComponentMaterial3Anim.presets.quick.duration
                                                easing.type: ComponentMaterial3Anim.presets.quick.easing
                                            }
                                        }

                                        Text {
                                            anchors.centerIn: parent
                                            anchors.horizontalCenterOffset: root.ccfg.sleepButtonIconHorizontalOffset
                                            text: "󰐥"
                                            font.family: Appearance.materialIconFont
                                            font.pixelSize: root.ccfg.sleepButtonIconSize
                                            color: root.primary
                                        }

                                        MouseArea {
                                            id: sleepMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                root.controlCenterService.close();
                                                ServicePowerMenu.show();
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                ComponentStyledFlickable {
                    id: contentFlick
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    contentHeight: innerContentColumn.height
                    clip: true

                    ColumnLayout {
                        id: innerContentColumn
                        width: contentFlick.width
                        spacing: root.ccfg.widgetSpacing

                        GridLayout {
                            Layout.fillWidth: true
                            columns: 2
                            rowSpacing: root.ccfg.widgetSpacing
                            columnSpacing: root.ccfg.widgetSpacing

                            ModulePowerProfileMenu {
                                id: powerProfileMenu
                                colors: root.colors
                                Layout.fillWidth: true
                                Layout.columnSpan: 2
                                icon: "󰓅"
                                label: "Power Profile"
                                activeColor: colors.primary
                            }

                            ModuleAudioOutputMenu {
                                id: audioOutputMenu
                                Layout.fillWidth: true
                                Layout.columnSpan: 2
                                activeColor: colors.primary
                            }

                            ModuleQuickToggle {
                                Layout.fillWidth: true
                                Layout.columnSpan: 1
                                icon: root.vpn.vpnOn ? "󰌆" : "󰌙"
                                label: root.vpn.vpnOn ? "Stop VPN" : "Start VPN"
                                subLabel: root.vpn.vpnOn ? "VPN ON" : "Start VPN"
                                active: root.vpn.vpnOn
                                activeColor: colors.primary
                                onClicked: root.vpn.toggle()
                            }

                            ModuleQuickToggle {
                                Layout.fillWidth: true
                                Layout.columnSpan: 1
                                icon: root.recorder.isRecording ? "󰛿" : "󰻃"
                                label: root.recorder.isRecording ? "Stop Recording" : "Record Screen"
                                subLabel: root.recorder.isRecording ? "Recording in progress" : "Start recording"
                                active: root.recorder.isRecording
                                activeColor: colors.primary
                                onClicked: root.recorder.toggleRecording()
                            }
                        }

                        ModuleMediaCard {
                            colors: root.colors
                            Layout.fillWidth: true
                        }
                        ModuleSystemStats {
                            colors: root.colors
                            Layout.fillWidth: true
                        }
                        ModuleNetworkStatus {
                            colors: root.colors
                            Layout.fillWidth: true
                        }
                        ModuleNotificationList {
                            colors: root.colors
                            Layout.fillWidth: true
                            Layout.preferredHeight: implicitHeight
                        }
                        Item {
                            Layout.preferredHeight: root.ccfg.sectionDividerHeight
                        }
                    }
                }
            }
        }
    }
}
