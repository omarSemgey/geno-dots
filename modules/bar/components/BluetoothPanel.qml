import QtQuick 6.10
import QtQuick.Layouts 6.10
import "../../.."

FocusScope {
    id: popupPanel

    signal closeRequested

    readonly property var cfg: Config
    readonly property var pcfg: Appearance.ui.panel
    readonly property var bluetooth: ServiceBluetooth
    property var colors: ServiceColors
    readonly property var devices: bluetooth.sortedDevices
    readonly property bool emptyView: !bluetooth.isEnabled || devices.length === 0

    readonly property color surface: colors.surface
    readonly property color surfaceContainer: colors.surfaceContainer
    readonly property color surfaceContainerHigh: colors.surfaceContainerHigh
    readonly property color primary: colors.primary
    readonly property color surfaceContent: colors.surfaceContent
    readonly property color surfaceVariantContent: colors.surfaceVariantContent

    function alpha(c, a) {
        return Qt.rgba(c.r, c.g, c.b, a);
    }

    implicitWidth: cfg.bar.popup.defaultWidth
    implicitHeight: contentColumn.implicitHeight + pcfg.padding * 2
    focus: true

    Keys.onEscapePressed: event => {
        closeRequested();
        event.accepted = true;
    }

    Rectangle {
        anchors.fill: parent
        radius: pcfg.cornerRadius
        color: surface

        ColumnLayout {
            id: contentColumn
            anchors.fill: parent
            anchors.margins: pcfg.padding
            spacing: pcfg.spacing

            // header: icon | title | switch (always the far right, however long the device name is)
            RowLayout {
                Layout.fillWidth: true
                spacing: pcfg.spacing

                Rectangle {
                    Layout.preferredWidth: pcfg.headerIconBox
                    Layout.preferredHeight: pcfg.headerIconBox
                    Layout.alignment: Qt.AlignVCenter
                    radius: pcfg.itemRadius
                    color: Qt.rgba(primary.r, primary.g, primary.b, Appearance.stateOpacity.accentContainer)

                    Text {
                        anchors.centerIn: parent
                        text: "󰂯"
                        font.family: Appearance.materialIconFont
                        font.pixelSize: pcfg.headerIconSize
                        color: primary
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    spacing: pcfg.microSpacing

                    Text {
                        Layout.fillWidth: true
                        text: "Bluetooth"
                        font.family: Appearance.fontFamily
                        font.pixelSize: pcfg.headerTitleSize + 1
                        font.weight: Font.Bold
                        color: surfaceVariantContent
                        elide: Text.ElideRight
                    }

                    Text {
                        Layout.fillWidth: true
                        text: bluetooth.deviceName !== "" ? bluetooth.deviceName : "No device connected"
                        font.family: Appearance.fontFamily
                        font.pixelSize: pcfg.itemSubtitleSize
                        color: bluetooth.deviceName !== "" ? primary : surfaceVariantContent
                        elide: Text.ElideRight
                    }
                }

                Rectangle {
                    id: bluetoothSwitch
                    Layout.preferredWidth: pcfg.toggleWidth
                    Layout.preferredHeight: pcfg.toggleHeight
                    Layout.alignment: Qt.AlignVCenter
                    radius: pcfg.toggleRadius
                    color: bluetooth.isEnabled ? primary : alpha(surfaceContent, Appearance.stateOpacity.focus)
                    border.width: bluetooth.isEnabled ? 0 : Appearance.ui.popup.borderWidth
                    border.color: alpha(surfaceContent, Appearance.stateOpacity.border)
                    Behavior on color {
                        ColorAnimation {
                            duration: ComponentMaterial3Anim.presets.quick.duration
                            easing.type: ComponentMaterial3Anim.presets.quick.easing
                        }
                    }

                    Rectangle {
                        width: pcfg.toggleKnobSize
                        height: pcfg.toggleKnobSize
                        radius: pcfg.toggleKnobRadius
                        anchors.verticalCenter: parent.verticalCenter
                        x: bluetooth.isEnabled ? parent.width - width - pcfg.microSpacing - pcfg.microSpacing / 2 : pcfg.microSpacing + pcfg.microSpacing / 2
                        color: bluetooth.isEnabled ? colors.primaryContent : alpha(surfaceVariantContent, Appearance.stateOpacity.soft)
                        Behavior on x {
                            NumberAnimation {
                                duration: ComponentMaterial3Anim.presets.quick.duration
                                easing.type: ComponentMaterial3Anim.presets.standard.easing
                            }
                        }
                        Behavior on color {
                            ColorAnimation {
                                duration: ComponentMaterial3Anim.presets.quick.duration
                                easing.type: ComponentMaterial3Anim.presets.quick.easing
                            }
                        }
                    }

                    // Hover and press feedback for the switch, like the KDE Connect buttons.
                    Rectangle {
                        anchors.fill: parent
                        radius: parent.radius
                        color: surfaceContent
                        opacity: switchArea.pressed ? Appearance.stateOpacity.pressed : switchArea.containsMouse ? Appearance.stateOpacity.hover : 0

                        Behavior on opacity {
                            NumberAnimation {
                                duration: ComponentMaterial3Anim.presets.quick.duration
                                easing.type: ComponentMaterial3Anim.presets.quick.easing
                            }
                        }
                    }

                    MouseArea {
                        id: switchArea
                        hoverEnabled: true
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: bluetooth.toggleEnabled()
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: pcfg.actionButtonHeight
                radius: pcfg.itemRadius
                color: !bluetooth.isEnabled ? popupPanel.alpha(surfaceVariantContent, Appearance.stateOpacity.disabledContainer) : scanArea.pressed ? Qt.tint(surfaceContainer, Qt.rgba(surfaceVariantContent.r, surfaceVariantContent.g, surfaceVariantContent.b, Appearance.stateOpacity.pressed)) : scanArea.containsMouse ? Qt.tint(surfaceContainer, Qt.rgba(surfaceVariantContent.r, surfaceVariantContent.g, surfaceVariantContent.b, Appearance.stateOpacity.hover)) : surfaceContainer
                Behavior on color {
                    ColorAnimation {
                        duration: ComponentMaterial3Anim.presets.quick.duration
                        easing.type: ComponentMaterial3Anim.presets.quick.easing
                    }
                }
                scale: scanArea.pressed ? 0.97 : 1.0
                Behavior on scale {
                    NumberAnimation {
                        duration: ComponentMaterial3Anim.presets.standard.duration
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: ComponentMaterial3Anim.presets.emphasized.curve
                    }
                }

                RowLayout {
                    anchors.centerIn: parent
                    spacing: Appearance.space.compact

                    Text {
                        id: scanIcon
                        text: bluetooth.discovering ? "󰑐" : "󰑓"
                        font.family: Appearance.materialIconFont
                        font.pixelSize: Appearance.typography.bodyLarge.size
                        color: !bluetooth.isEnabled ? popupPanel.alpha(surfaceVariantContent, Appearance.stateOpacity.disabled) : bluetooth.discovering ? primary : surfaceVariantContent
                        Behavior on color {
                            ColorAnimation {
                                duration: ComponentMaterial3Anim.presets.quick.duration
                                easing.type: ComponentMaterial3Anim.presets.quick.easing
                            }
                        }

                        RotationAnimation on rotation {
                            running: ComponentMaterial3Anim.enabled && bluetooth.discovering
                            from: 0
                            to: 360
                            duration: ComponentMaterial3Anim.presets.continuous.duration + 100
                            easing.type: ComponentMaterial3Anim.presets.continuous.easing
                            loops: Animation.Infinite
                            onRunningChanged: if (!running)
                                scanIcon.rotation = 0
                        }
                    }

                    Text {
                        text: bluetooth.discovering ? "Scanning..." : "Scan for devices"
                        font.family: Appearance.fontFamily
                        font.pixelSize: pcfg.actionButtonFontSize
                        font.weight: Font.Medium
                        color: !bluetooth.isEnabled ? popupPanel.alpha(surfaceVariantContent, Appearance.stateOpacity.disabled) : surfaceVariantContent
                    }
                }

                MouseArea {
                    id: scanArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    enabled: bluetooth.isEnabled
                    onClicked: bluetooth.toggleDiscovery()
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: popupPanel.emptyView ? cfg.bar.bluetoothPanel.emptyStateHeight : Math.min(deviceList.contentHeight + cfg.bar.bluetoothPanel.listExtra, cfg.bar.bluetoothPanel.listMaxHeight)
                Behavior on Layout.preferredHeight {
                    NumberAnimation {
                        duration: ComponentMaterial3Anim.presets.standard.duration
                        easing.type: ComponentMaterial3Anim.presets.standard.easing
                    }
                }
                radius: Appearance.shape.panel
                color: surfaceContainerHigh
                clip: true

                ListView {
                    id: deviceList
                    anchors.fill: parent
                    anchors.margins: cfg.bar.bluetoothPanel.listPadding
                    spacing: pcfg.listSpacing - 2
                    model: bluetooth.isEnabled ? devices : []
                    clip: true

                    delegate: Rectangle {
                        id: deviceItem
                        width: deviceList.width
                        height: pcfg.itemActionHeight
                        radius: pcfg.itemRadius
                        color: itemArea.pressed ? Qt.rgba(surfaceContent.r, surfaceContent.g, surfaceContent.b, Appearance.stateOpacity.pressed) : itemArea.containsMouse ? Qt.rgba(surfaceContent.r, surfaceContent.g, surfaceContent.b, Appearance.stateOpacity.hover) : popupPanel.alpha(surfaceContent, 0)
                        Behavior on color {
                            ColorAnimation {
                                duration: ComponentMaterial3Anim.presets.quick.duration
                                easing.type: ComponentMaterial3Anim.presets.quick.easing
                            }
                        }

                        required property var modelData
                        property bool isConnected: modelData.connected

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: pcfg.itemPadding
                            anchors.rightMargin: pcfg.itemPadding
                            spacing: pcfg.contentSpacing

                            Text {
                                text: {
                                    const icon = deviceItem.modelData.icon || "";
                                    if (icon.includes("audio"))
                                        return "󰋋";
                                    if (icon.includes("phone"))
                                        return "󰄜";
                                    if (icon.includes("computer"))
                                        return "󰌢";
                                    if (icon.includes("mouse"))
                                        return "󰍽";
                                    if (icon.includes("keyboard"))
                                        return "󰌌";
                                    return "󰂯";
                                }
                                font.family: Appearance.materialIconFont
                                font.pixelSize: pcfg.itemIconSize
                                color: isConnected ? primary : surfaceVariantContent
                                Behavior on color {
                                    ColorAnimation {
                                        duration: ComponentMaterial3Anim.presets.quick.duration
                                        easing.type: ComponentMaterial3Anim.presets.quick.easing
                                    }
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: pcfg.microSpacing

                                Text {
                                    text: deviceItem.modelData.name
                                    font.family: Appearance.fontFamily
                                    font.pixelSize: pcfg.actionButtonFontSize
                                    font.weight: Font.Medium
                                    color: surfaceVariantContent
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true
                                }

                                Text {
                                    text: bluetooth.statusOf(deviceItem.modelData)
                                    font.family: Appearance.fontFamily
                                    font.pixelSize: pcfg.itemSubtitleSize - 1
                                    color: isConnected ? primary : surfaceVariantContent
                                    Behavior on color {
                                        ColorAnimation {
                                            duration: ComponentMaterial3Anim.presets.quick.duration
                                            easing.type: ComponentMaterial3Anim.presets.quick.easing
                                        }
                                    }
                                }
                            }

                            Rectangle {
                                width: pcfg.actionIconSize
                                height: pcfg.actionIconSize
                                radius: pcfg.actionIconRadius
                                color: actionArea.pressed ? Qt.rgba(primary.r, primary.g, primary.b, Appearance.stateOpacity.focus) : popupPanel.alpha(primary, 0)
                                Behavior on color {
                                    ColorAnimation {
                                        duration: ComponentMaterial3Anim.presets.micro.duration
                                        easing.type: ComponentMaterial3Anim.presets.micro.easing
                                    }
                                }
                                scale: actionArea.pressed ? 0.9 : 1.0
                                Behavior on scale {
                                    NumberAnimation {
                                        duration: ComponentMaterial3Anim.presets.standard.duration
                                        easing.type: Easing.BezierSpline
                                        easing.bezierCurve: ComponentMaterial3Anim.presets.emphasized.curve
                                    }
                                }

                                Text {
                                    anchors.centerIn: parent
                                    text: isConnected ? "󰌊" : "󰌘"
                                    font.family: Appearance.materialIconFont
                                    font.pixelSize: pcfg.itemTitleSize
                                    color: isConnected ? primary : surfaceVariantContent
                                    Behavior on color {
                                        ColorAnimation {
                                            duration: ComponentMaterial3Anim.presets.quick.duration
                                            easing.type: ComponentMaterial3Anim.presets.quick.easing
                                        }
                                    }
                                }

                                MouseArea {
                                    id: actionArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        if (isConnected)
                                            bluetooth.disconnect(deviceItem.modelData);
                                        else
                                            bluetooth.connect(deviceItem.modelData);
                                    }
                                }
                            }
                        }

                        MouseArea {
                            id: itemArea
                            anchors.fill: parent
                            hoverEnabled: true
                            z: -1
                        }
                    }
                }

                ColumnLayout {
                    anchors.centerIn: parent
                    visible: popupPanel.emptyView
                    spacing: Appearance.space.compact

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: "󰂲"
                        font.family: Appearance.materialIconFont
                        font.pixelSize: pcfg.emptyIconSize - 4
                        color: Qt.rgba(surfaceContent.r, surfaceContent.g, surfaceContent.b, Appearance.stateOpacity.border)
                    }

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: bluetooth.isEnabled ? "No devices found" : "Bluetooth disabled"
                        font.family: Appearance.fontFamily
                        font.pixelSize: pcfg.emptySubtitleSize + 1
                        color: surfaceVariantContent
                    }
                }
            }
        }

        // The bottom padding is the settings hit target. Keeping it outside
        // the column means no invisible row reserves height below the list.
        MouseArea {
            anchors {
                left: parent.left
                right: parent.right
                bottom: parent.bottom
            }
            height: pcfg.padding
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                bluetooth.openSettings();
                popupPanel.closeRequested();
            }
        }
    }
}
