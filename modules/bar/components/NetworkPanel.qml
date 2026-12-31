import QtQuick 6.10
import QtQuick.Layouts 6.10
import QtQuick.Controls 6.10 as QQC
import "../../.."

FocusScope {
    id: popupPanel

    signal closeRequested
    readonly property var cfg: Config
    readonly property var pcfg: Appearance.ui.panel
    property var colors: ServiceColors
    readonly property var network: ServiceNetwork
    readonly property var sortedNetworks: network.sortedNetworks

    readonly property color surface: colors.surface
    readonly property color surfaceContainer: colors.surfaceContainer
    readonly property color surfaceContainerHigh: colors.surfaceContainerHigh
    readonly property color primary: colors.primary
    readonly property color surfaceContent: colors.surfaceContent
    readonly property color surfaceVariantContent: colors.surfaceVariantContent

    // Show/hide states are derived from config rather than hard-coded 0/1
    // opacity literals.
    readonly property real shownOpacity: Appearance.transparency.full
    readonly property real hiddenOpacity: Appearance.ui.popup.backgroundOpacity - Appearance.ui.popup.backgroundOpacity
    readonly property real neutralScale: Appearance.transparency.full

    function alpha(c, a) {
        return Qt.rgba(c.r, c.g, c.b, a);
    }

    // QR state, payload and image URL live in ServiceNetwork; the panel just
    // renders the current state.
    readonly property bool qrOpen: network.qrOpen
    readonly property int qrBodyMin: cfg.bar.networkPanel.qrImageSize + Appearance.space.relaxed + pcfg.contentSpacing * 2 + pcfg.padding * 2 + cfg.bar.networkPanel.qrTitleSize + cfg.bar.networkPanel.qrHintSize + pcfg.microSpacing * 2

    // The grow animation is driven from the click handler, before the PSK lookup
    // and qrencode start. Keeping it separate from qrOpen means the view reacts
    // on the same frame as the tap instead of waiting for the generated image.
    property real qrViewScale: ComponentMaterial3Anim.scale.pressed

    Behavior on qrViewScale {
        NumberAnimation {
            duration: ComponentMaterial3Anim.presets.standard.duration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: ComponentMaterial3Anim.presets.emphasized.curve
        }
    }

    Connections {
        target: network

        function onQrOpenChanged() {
            if (!qrOpen)
                popupPanel.qrViewScale = ComponentMaterial3Anim.scale.pressed;
        }
    }
    readonly property int popupMaxHeight: Appearance.ui.window.keybindsHeight

    implicitWidth: pcfg.networkWidth
    implicitHeight: Math.min(contentColumn.implicitHeight + pcfg.padding * 2, popupMaxHeight)
    focus: true

    Keys.onEscapePressed: event => {
        if (passwordDialog.isOpen)
            passwordDialog.close();
        else if (qrOpen)
            network.closeWifiQr();
        else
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

            // ---- header: icon (back button in QR view) | title | QR | switch (always far right)
            RowLayout {
                Layout.fillWidth: true
                spacing: pcfg.spacing

                Rectangle {
                    Layout.preferredWidth: pcfg.headerIconBox
                    Layout.preferredHeight: pcfg.headerIconBox
                    Layout.alignment: Qt.AlignVCenter
                    radius: pcfg.itemRadius
                    scale: backArea.pressed ? ComponentMaterial3Anim.scale.pressed : neutralScale
                    color: qrOpen && backArea.containsMouse ? alpha(primary, Appearance.stateOpacity.accentBorder) : alpha(primary, Appearance.stateOpacity.accentContainer)
                    Behavior on color {
                        ColorAnimation {
                            duration: ComponentMaterial3Anim.presets.quick.duration
                            easing.type: ComponentMaterial3Anim.presets.quick.easing
                        }
                    }
                    Behavior on scale {
                        NumberAnimation {
                            duration: ComponentMaterial3Anim.presets.micro.duration
                            easing.type: ComponentMaterial3Anim.presets.micro.easing
                        }
                    }

                    Text {
                        anchors.centerIn: parent
                        text: "󰖩"
                        font.family: Appearance.materialIconFont
                        font.pixelSize: pcfg.headerIconSize
                        color: primary
                        opacity: qrOpen ? hiddenOpacity : shownOpacity
                        Behavior on opacity {
                            NumberAnimation {
                                duration: ComponentMaterial3Anim.presets.quick.duration
                                easing.type: ComponentMaterial3Anim.presets.quick.easing
                            }
                        }
                    }

                    Text {
                        anchors.centerIn: parent
                        text: "󰁍"
                        font.family: Appearance.materialIconFont
                        font.pixelSize: pcfg.headerIconSize
                        color: primary
                        opacity: qrOpen ? shownOpacity : hiddenOpacity
                        Behavior on opacity {
                            NumberAnimation {
                                duration: ComponentMaterial3Anim.presets.quick.duration
                                easing.type: ComponentMaterial3Anim.presets.quick.easing
                            }
                        }
                    }

                    MouseArea {
                        id: backArea
                        anchors.fill: parent
                        enabled: qrOpen
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: network.closeWifiQr()
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    spacing: pcfg.microSpacing

                    Text {
                        Layout.fillWidth: true
                        text: qrOpen ? "Share network" : "WiFi Networks"
                        font.family: Appearance.fontFamily
                        font.pixelSize: pcfg.headerTitleSize + pcfg.microSpacing / 2
                        font.weight: Font.Bold
                        color: surfaceVariantContent
                        elide: Text.ElideRight
                    }

                    Text {
                        Layout.fillWidth: true
                        text: qrOpen ? network.qrSsid : (network.active ? network.active.ssid : "Not connected")
                        font.family: Appearance.fontFamily
                        font.pixelSize: pcfg.itemSubtitleSize
                        color: qrOpen ? primary : surfaceVariantContent
                        elide: Text.ElideRight
                    }
                }

                Rectangle {
                    id: qrButton
                    visible: network.connected
                    Layout.preferredWidth: pcfg.headerIconBox
                    Layout.preferredHeight: pcfg.headerIconBox
                    Layout.alignment: Qt.AlignVCenter
                    radius: pcfg.itemRadius
                    scale: qrArea.pressed ? ComponentMaterial3Anim.scale.pressed : neutralScale
                    color: qrOpen ? primary : qrArea.containsMouse ? alpha(primary, Appearance.stateOpacity.accentContainer) : surfaceContainerHigh
                    border.width: qrOpen ? 0 : Appearance.ui.popup.borderWidth
                    border.color: qrArea.containsMouse ? alpha(primary, Appearance.stateOpacity.accentBorder) : alpha(surfaceContent, Appearance.stateOpacity.divider)
                    Behavior on color {
                        ColorAnimation {
                            duration: ComponentMaterial3Anim.presets.quick.duration
                            easing.type: ComponentMaterial3Anim.presets.quick.easing
                        }
                    }
                    Behavior on border.color {
                        ColorAnimation {
                            duration: ComponentMaterial3Anim.presets.quick.duration
                            easing.type: ComponentMaterial3Anim.presets.quick.easing
                        }
                    }
                    Behavior on scale {
                        NumberAnimation {
                            duration: ComponentMaterial3Anim.presets.micro.duration
                            easing.type: ComponentMaterial3Anim.presets.micro.easing
                        }
                    }

                    Text {
                        anchors.centerIn: parent
                        text: "󰐲"
                        font.family: Appearance.materialIconFont
                        font.pixelSize: cfg.bar.networkPanel.qrButtonSize
                        color: qrOpen ? colors.primaryContent : qrArea.containsMouse ? primary : surfaceVariantContent
                        Behavior on color {
                            ColorAnimation {
                                duration: ComponentMaterial3Anim.presets.quick.duration
                                easing.type: ComponentMaterial3Anim.presets.quick.easing
                            }
                        }
                    }

                    MouseArea {
                        id: qrArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            const opening = !qrOpen;
                            popupPanel.qrViewScale = opening ? neutralScale : ComponentMaterial3Anim.scale.pressed;
                            if (opening)
                                network.openWifiQr();
                            else
                                network.closeWifiQr();
                        }
                    }
                }

                Rectangle {
                    id: wifiSwitch
                    Layout.preferredWidth: pcfg.toggleWidth
                    Layout.preferredHeight: pcfg.toggleHeight
                    Layout.alignment: Qt.AlignVCenter
                    radius: pcfg.toggleRadius
                    color: network.wifiEnabled ? primary : alpha(surfaceContent, Appearance.stateOpacity.focus)
                    border.width: network.wifiEnabled ? 0 : Appearance.ui.popup.borderWidth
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
                        x: network.wifiEnabled ? parent.width - width - pcfg.microSpacing - pcfg.microSpacing / 2 : pcfg.microSpacing + pcfg.microSpacing / 2
                        color: network.wifiEnabled ? colors.primaryContent : alpha(surfaceVariantContent, Appearance.stateOpacity.soft)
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
                        onClicked: network.toggleWifi()
                    }
                }
            }

            // ---- body: network list and QR view share one slot. The body takes
            // whatever height is left after the header; the list view inside
            // shrinks with it and stays scrollable instead of being clipped.
            Item {
                id: bodyStack
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumHeight: 0
                Layout.preferredHeight: qrOpen ? qrBodyMin : listColumn.implicitHeight
                Behavior on Layout.preferredHeight {
                    NumberAnimation {
                        duration: ComponentMaterial3Anim.presets.standard.duration
                        easing.type: ComponentMaterial3Anim.presets.standard.easing
                    }
                }

                ColumnLayout {
                    id: listColumn
                    anchors.fill: parent
                    spacing: pcfg.spacing
                    opacity: qrOpen ? hiddenOpacity : shownOpacity
                    visible: opacity > hiddenOpacity
                    Behavior on opacity {
                        NumberAnimation {
                            duration: ComponentMaterial3Anim.presets.quick.duration
                            easing.type: ComponentMaterial3Anim.presets.quick.easing
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: pcfg.actionButtonHeight
                        radius: pcfg.itemRadius
                        color: !network.wifiEnabled ? popupPanel.alpha(surfaceContent, Appearance.stateOpacity.disabledContainer) : scanArea.pressed ? Qt.tint(surfaceContainer, Qt.rgba(surfaceContent.r, surfaceContent.g, surfaceContent.b, Appearance.stateOpacity.pressed)) : scanArea.containsMouse ? Qt.tint(surfaceContainer, Qt.rgba(surfaceContent.r, surfaceContent.g, surfaceContent.b, Appearance.stateOpacity.hover)) : surfaceContainer
                        Behavior on color {
                            ColorAnimation {
                                duration: ComponentMaterial3Anim.presets.quick.duration
                                easing.type: ComponentMaterial3Anim.presets.quick.easing
                            }
                        }
                        scale: scanArea.pressed ? ComponentMaterial3Anim.scale.pressed : neutralScale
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
                                text: network.scanning ? "󰑐" : "󰑓"
                                font.family: Appearance.materialIconFont
                                font.pixelSize: Appearance.typography.bodyLarge.size
                                color: !network.wifiEnabled ? popupPanel.alpha(surfaceVariantContent, Appearance.stateOpacity.disabled) : network.scanning ? primary : surfaceVariantContent
                                Behavior on color {
                                    ColorAnimation {
                                        duration: ComponentMaterial3Anim.presets.quick.duration
                                        easing.type: ComponentMaterial3Anim.presets.quick.easing
                                    }
                                }

                                RotationAnimation on rotation {
                                    running: ComponentMaterial3Anim.enabled && network.scanning
                                    from: 0
                                    to: 360
                                    duration: ComponentMaterial3Anim.presets.continuous.duration
                                    easing.type: ComponentMaterial3Anim.presets.continuous.easing
                                    loops: Animation.Infinite
                                    onRunningChanged: if (!running)
                                        scanIcon.rotation = 0
                                }
                            }

                            Text {
                                text: network.scanning ? "Scanning..." : "Scan networks"
                                font.family: Appearance.fontFamily
                                font.pixelSize: pcfg.actionButtonFontSize
                                font.weight: Font.Medium
                                color: !network.wifiEnabled ? popupPanel.alpha(surfaceVariantContent, Appearance.stateOpacity.disabled) : surfaceVariantContent
                            }
                        }

                        MouseArea {
                            id: scanArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            enabled: network.wifiEnabled
                            onClicked: network.rescanWifi()
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.minimumHeight: network.noNetworks ? cfg.bar.networkPanel.emptyStateHeight : 0
                        Layout.preferredHeight: network.noNetworks ? cfg.bar.networkPanel.emptyStateHeight : Math.min(networkList.contentHeight + cfg.bar.networkPanel.listExtra, cfg.bar.networkPanel.listMaxHeight)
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
                            id: networkList
                            anchors.fill: parent
                            anchors.margins: cfg.bar.networkPanel.listPadding
                            spacing: pcfg.microSpacing
                            model: sortedNetworks
                            clip: true

                            delegate: Rectangle {
                                id: networkItem
                                width: networkList.width
                                height: pcfg.itemActionHeight
                                radius: pcfg.itemRadius
                                color: itemArea.pressed ? Qt.rgba(surfaceContent.r, surfaceContent.g, surfaceContent.b, Appearance.stateOpacity.pressed) : itemArea.containsMouse ? Qt.rgba(surfaceContent.r, surfaceContent.g, surfaceContent.b, Appearance.stateOpacity.hover) : popupPanel.alpha(surfaceContent, hiddenOpacity)
                                Behavior on color {
                                    ColorAnimation {
                                        duration: ComponentMaterial3Anim.presets.quick.duration
                                        easing.type: ComponentMaterial3Anim.presets.quick.easing
                                    }
                                }

                                required property var modelData
                                property bool isActive: modelData.active

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: pcfg.itemPadding
                                    anchors.rightMargin: pcfg.itemPadding
                                    spacing: pcfg.contentSpacing

                                    Text {
                                        text: networkItem.modelData.signalIcon
                                        font.family: Appearance.materialIconFont
                                        font.pixelSize: pcfg.itemIconSize
                                        color: isActive ? primary : surfaceVariantContent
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

                                        RowLayout {
                                            spacing: pcfg.listGap
                                            Text {
                                                text: networkItem.modelData.ssid
                                                font.family: Appearance.fontFamily
                                                font.pixelSize: pcfg.actionButtonFontSize
                                                font.weight: Font.Medium
                                                color: surfaceVariantContent
                                                elide: Text.ElideRight
                                                Layout.fillWidth: true
                                            }
                                            Text {
                                                visible: networkItem.modelData.isSecure
                                                text: "󰌾"
                                                font.family: Appearance.materialIconFont
                                                font.pixelSize: Appearance.typography.caption.size
                                                color: surfaceVariantContent
                                            }
                                        }

                                        Text {
                                            text: isActive ? "Connected" : `${networkItem.modelData.strength}%`
                                            font.family: Appearance.fontFamily
                                            font.pixelSize: pcfg.itemSubtitleSize - pcfg.microSpacing / 2
                                            color: isActive ? primary : surfaceVariantContent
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
                                        color: actionArea.pressed ? Qt.rgba(primary.r, primary.g, primary.b, Appearance.stateOpacity.focus) : popupPanel.alpha(primary, hiddenOpacity)
                                        Behavior on color {
                                            ColorAnimation {
                                                duration: ComponentMaterial3Anim.presets.micro.duration
                                                easing.type: ComponentMaterial3Anim.presets.micro.easing
                                            }
                                        }
                                        scale: actionArea.pressed ? cfg.bar.networkPanel.actionScale : neutralScale
                                        Behavior on scale {
                                            NumberAnimation {
                                                duration: ComponentMaterial3Anim.presets.standard.duration
                                                easing.type: Easing.BezierSpline
                                                easing.bezierCurve: ComponentMaterial3Anim.presets.emphasized.curve
                                            }
                                        }

                                        Text {
                                            anchors.centerIn: parent
                                            text: isActive ? "󰌊" : "󰌘"
                                            font.family: Appearance.materialIconFont
                                            font.pixelSize: pcfg.itemTitleSize
                                            color: isActive ? primary : surfaceVariantContent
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
                                                if (!network.connectSelected(networkItem.modelData.ssid)) {
                                                    passwordDialog.networkSSID = networkItem.modelData.ssid;
                                                    passwordDialog.open();
                                                }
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
                            visible: network.noNetworks
                            spacing: Appearance.space.compact

                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: "󰖪"
                                font.family: Appearance.materialIconFont
                                font.pixelSize: pcfg.emptyIconSize - Appearance.space.tiny
                                color: alpha(surfaceVariantContent, Appearance.stateOpacity.border)
                            }

                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: network.wifiEnabled ? "No networks found" : "WiFi disabled"
                                font.family: Appearance.fontFamily
                                font.pixelSize: pcfg.emptySubtitleSize + pcfg.microSpacing / 2
                                color: surfaceVariantContent
                            }
                        }
                    }
                }

                Rectangle {
                    id: qrView
                    anchors.fill: parent
                    radius: Appearance.shape.panel
                    color: surfaceContainerHigh
                    border.width: Appearance.ui.popup.borderWidth
                    border.color: alpha(surfaceContent, Appearance.stateOpacity.divider)
                    clip: true
                    opacity: qrOpen ? shownOpacity : hiddenOpacity
                    scale: popupPanel.qrViewScale
                    visible: opacity > hiddenOpacity
                    Behavior on opacity {
                        NumberAnimation {
                            duration: ComponentMaterial3Anim.presets.standard.duration
                            easing.type: ComponentMaterial3Anim.presets.standard.easing
                        }
                    }

                    // faint accent glow behind the code
                    Rectangle {
                        anchors.fill: parent
                        radius: parent.radius
                        gradient: Gradient {
                            GradientStop {
                                position: 0.0
                                color: alpha(primary, Appearance.stateOpacity.accentWhisper)
                            }
                            GradientStop {
                                position: 0.6
                                color: alpha(primary, hiddenOpacity)
                            }
                        }
                    }

                    ColumnLayout {
                        anchors.centerIn: parent
                        width: parent.width - pcfg.padding * 2
                        spacing: pcfg.contentSpacing

                        // the code sits on a white tile (needed for scanning) wrapped in scanner corners
                        Item {
                            Layout.alignment: Qt.AlignHCenter
                            Layout.preferredWidth: cfg.bar.networkPanel.qrImageSize + cfg.bar.networkPanel.qrDialogPadding + Appearance.space.tiny
                            Layout.preferredHeight: cfg.bar.networkPanel.qrImageSize + cfg.bar.networkPanel.qrDialogPadding + Appearance.space.tiny

                            Rectangle {
                                id: qrTile
                                anchors.centerIn: parent
                                width: cfg.bar.networkPanel.qrImageSize
                                height: width
                                radius: pcfg.itemRadius + Appearance.space.tiny
                                color: cfg.palette.white

                                Image {
                                    id: qrImage
                                    anchors.fill: parent
                                    anchors.margins: cfg.bar.networkPanel.qrDialogPadding
                                    cache: false
                                    fillMode: Image.PreserveAspectFit
                                    source: network.qrImageSource
                                    opacity: status === Image.Ready ? shownOpacity : hiddenOpacity
                                    Behavior on opacity {
                                        NumberAnimation {
                                            duration: ComponentMaterial3Anim.presets.standard.duration
                                            easing.type: ComponentMaterial3Anim.presets.standard.easing
                                        }
                                    }
                                }

                                Text {
                                    id: qrSpinner
                                    anchors.centerIn: parent
                                    visible: qrImage.status !== Image.Ready
                                    text: "󰑐"
                                    font.family: Appearance.materialIconFont
                                    font.pixelSize: pcfg.emptyIconSize
                                    color: alpha(cfg.palette.background, Appearance.stateOpacity.dim)

                                    RotationAnimation on rotation {
                                        running: ComponentMaterial3Anim.enabled && qrSpinner.visible && qrView.visible
                                        from: 0
                                        to: 360
                                        duration: ComponentMaterial3Anim.presets.continuous.duration
                                        easing.type: ComponentMaterial3Anim.presets.continuous.easing
                                        loops: Animation.Infinite
                                    }
                                }
                            }

                            Item {
                                id: scanFrame
                                anchors.fill: parent
                                opacity: shownOpacity

                                SequentialAnimation on opacity {
                                    running: ComponentMaterial3Anim.enabled && qrView.visible
                                    loops: Animation.Infinite
                                    NumberAnimation {
                                        to: Appearance.stateOpacity.selectedBorder
                                        duration: ComponentMaterial3Anim.presets.continuous.duration
                                        easing.type: ComponentMaterial3Anim.presets.continuous.easing
                                    }
                                    NumberAnimation {
                                        to: Appearance.transparency.full
                                        duration: ComponentMaterial3Anim.presets.continuous.duration
                                        easing.type: ComponentMaterial3Anim.presets.continuous.easing
                                    }
                                }

                                Repeater {
                                    model: 4

                                    Item {
                                        id: corner
                                        required property int index
                                        readonly property bool atRight: index % 2 === 1
                                        readonly property bool atBottom: index >= 2
                                        readonly property real stroke: Appearance.ui.popup.searchFocusRingWidth

                                        width: pcfg.toggleHeight + pcfg.microSpacing
                                        height: pcfg.toggleHeight + pcfg.microSpacing
                                        x: atRight ? scanFrame.width - width : 0
                                        y: atBottom ? scanFrame.height - height : 0

                                        // Stop the horizontal arm before the vertical arm so
                                        // the vertex is not painted twice and glows brighter.
                                        Rectangle {
                                            width: parent.width - corner.stroke
                                            height: corner.stroke
                                            radius: Appearance.ui.popup.listIndicatorRadius
                                            x: corner.atRight ? 0 : corner.stroke
                                            y: corner.atBottom ? parent.height - height : 0
                                            color: primary
                                        }

                                        Rectangle {
                                            width: corner.stroke
                                            height: parent.height
                                            radius: Appearance.ui.popup.listIndicatorRadius
                                            x: corner.atRight ? parent.width - width : 0
                                            color: primary
                                        }
                                    }
                                }
                            }
                        }

                        Text {
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            text: network.qrSsid
                            font.family: Appearance.fontFamily
                            font.pixelSize: cfg.bar.networkPanel.qrTitleSize + pcfg.microSpacing
                            font.weight: Font.DemiBold
                            color: surfaceContent
                            elide: Text.ElideRight
                        }

                        Rectangle {
                            Layout.alignment: Qt.AlignHCenter
                            Layout.preferredWidth: hintRow.implicitWidth + pcfg.itemPadding * 2
                            Layout.preferredHeight: pcfg.toggleHeight + pcfg.microSpacing
                            radius: height / 2
                            color: alpha(primary, Appearance.stateOpacity.accentContainer)

                            RowLayout {
                                id: hintRow
                                anchors.centerIn: parent
                                spacing: Appearance.space.compact - pcfg.microSpacing

                                Text {
                                    text: "󰄜"
                                    font.family: Appearance.materialIconFont
                                    font.pixelSize: cfg.bar.networkPanel.qrHintSize + Appearance.space.tiny - pcfg.microSpacing / 2
                                    color: primary
                                }

                                Text {
                                    text: "Scan to join this network"
                                    font.family: Appearance.fontFamily
                                    font.pixelSize: cfg.bar.networkPanel.qrHintSize + pcfg.microSpacing / 2
                                    font.weight: Font.Medium
                                    color: primary
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    Item {
        id: passwordDialog
        anchors.fill: parent
        visible: opacity > hiddenOpacity
        z: 100

        property string networkSSID: ""
        property bool isOpen: false

        opacity: hiddenOpacity

        function open() {
            isOpen = true;
        }
        function close() {
            isOpen = false;
        }

        onVisibleChanged: {
            if (visible && isOpen)
                passwordInput.forceActiveFocus();
            else if (!visible)
                passwordInput.text = "";
        }

        states: State {
            name: "open"
            when: passwordDialog.isOpen
            PropertyChanges {
                target: passwordDialog
                opacity: shownOpacity
            }
            PropertyChanges {
                target: dialogCard
                scale: neutralScale
            }
        }

        transitions: [
            Transition {
                to: "open"
                ParallelAnimation {
                    NumberAnimation {
                        target: passwordDialog
                        property: "opacity"
                        duration: ComponentMaterial3Anim.presets.quick.duration
                        easing.type: ComponentMaterial3Anim.presets.quick.easing
                    }
                    NumberAnimation {
                        target: dialogCard
                        property: "scale"
                        duration: ComponentMaterial3Anim.presets.standard.duration
                        easing.type: ComponentMaterial3Anim.presets.emphasized.easing
                    }
                }
            },
            Transition {
                from: "open"
                ParallelAnimation {
                    NumberAnimation {
                        target: passwordDialog
                        property: "opacity"
                        duration: ComponentMaterial3Anim.presets.micro.duration
                        easing.type: ComponentMaterial3Anim.presets.micro.easing
                    }
                    NumberAnimation {
                        target: dialogCard
                        property: "scale"
                        to: cfg.bar.networkPanel.actionScale
                        duration: ComponentMaterial3Anim.presets.micro.duration
                        easing.type: ComponentMaterial3Anim.presets.micro.easing
                    }
                }
            }
        ]

        Rectangle {
            anchors.fill: parent
            color: alpha(cfg.palette.background, Appearance.stateOpacity.scrimStrong)
            radius: pcfg.cornerRadius
            MouseArea {
                anchors.fill: parent
                onClicked: passwordDialog.close()
            }
        }

        Rectangle {
            id: dialogCard
            anchors.centerIn: parent
            width: pcfg.dialogWidth
            height: dialogColumn.implicitHeight + pcfg.dialogPaddingVertical
            radius: pcfg.cornerRadius
            color: surface
            scale: cfg.bar.networkPanel.actionScale

            ColumnLayout {
                id: dialogColumn
                anchors.fill: parent
                anchors.margins: cfg.bar.networkPanel.actionMargin
                spacing: pcfg.dialogSpacing

                Text {
                    text: "Enter Password"
                    font.family: Appearance.fontFamily
                    font.pixelSize: pcfg.itemTitleSize
                    font.weight: Font.Bold
                    color: surfaceVariantContent
                }

                Text {
                    text: passwordDialog.networkSSID
                    font.family: Appearance.fontFamily
                    font.pixelSize: pcfg.itemSubtitleSize
                    color: surfaceVariantContent
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: pcfg.dialogFieldHeight
                    radius: pcfg.itemRadius
                    color: surfaceContainer
                    border.color: passwordInput.activeFocus ? primary : popupPanel.alpha(primary, hiddenOpacity)
                    border.width: Appearance.ui.popup.borderWidth
                    Behavior on border.color {
                        ColorAnimation {
                            duration: ComponentMaterial3Anim.presets.quick.duration
                            easing.type: ComponentMaterial3Anim.presets.quick.easing
                        }
                    }

                    QQC.TextField {
                        id: passwordInput
                        anchors.fill: parent
                        anchors.margins: cfg.bar.networkPanel.rowMargin
                        placeholderText: "Password"
                        echoMode: QQC.TextField.Password
                        color: surfaceVariantContent
                        background: Item {}
                        font.family: Appearance.fontFamily
                        font.pixelSize: Appearance.typography.captionLarge.size

                        onAccepted: {
                            if (text.length > 0) {
                                network.connectToNetwork(passwordDialog.networkSSID, text);
                                passwordDialog.close();
                            }
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: pcfg.contentSpacing

                    Item {
                        Layout.fillWidth: true
                    }

                    Rectangle {
                        width: pcfg.dialogLabelWidth
                        height: pcfg.headerCloseSize
                        radius: pcfg.headerCloseSize / 2
                        color: cancelBtn.pressed ? Qt.rgba(surfaceContent.r, surfaceContent.g, surfaceContent.b, Appearance.stateOpacity.pressed) : cancelBtn.containsMouse ? Qt.rgba(surfaceContent.r, surfaceContent.g, surfaceContent.b, Appearance.stateOpacity.hover) : popupPanel.alpha(surfaceContent, hiddenOpacity)
                        Behavior on color {
                            ColorAnimation {
                                duration: ComponentMaterial3Anim.presets.quick.duration
                                easing.type: ComponentMaterial3Anim.presets.quick.easing
                            }
                        }
                        scale: cancelBtn.pressed ? ComponentMaterial3Anim.scale.pressed : neutralScale
                        Behavior on scale {
                            NumberAnimation {
                                duration: ComponentMaterial3Anim.presets.standard.duration
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: ComponentMaterial3Anim.presets.emphasized.curve
                            }
                        }

                        Text {
                            anchors.centerIn: parent
                            text: "Cancel"
                            font.family: Appearance.fontFamily
                            font.pixelSize: pcfg.actionButtonFontSize
                            color: surfaceVariantContent
                        }

                        MouseArea {
                            id: cancelBtn
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: passwordDialog.close()
                        }
                    }

                    Rectangle {
                        width: pcfg.dialogButtonWidth
                        height: pcfg.headerCloseSize
                        radius: pcfg.headerCloseSize / 2
                        color: passwordInput.text.length > 0 ? primary : alpha(primary, Appearance.stateOpacity.dim)
                        Behavior on color {
                            ColorAnimation {
                                duration: ComponentMaterial3Anim.presets.quick.duration
                                easing.type: ComponentMaterial3Anim.presets.quick.easing
                            }
                        }
                        scale: connectBtn.pressed ? ComponentMaterial3Anim.scale.pressed : neutralScale
                        Behavior on scale {
                            NumberAnimation {
                                duration: ComponentMaterial3Anim.presets.standard.duration
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: ComponentMaterial3Anim.presets.emphasized.curve
                            }
                        }

                        Text {
                            anchors.centerIn: parent
                            text: "Connect"
                            font.family: Appearance.fontFamily
                            font.pixelSize: pcfg.actionButtonFontSize
                            font.weight: Font.Medium
                            color: cfg.palette.white
                        }

                        MouseArea {
                            id: connectBtn
                            anchors.fill: parent
                            enabled: passwordInput.text.length > 0
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                network.connectToNetwork(passwordDialog.networkSSID, passwordInput.text);
                                passwordDialog.close();
                            }
                        }
                    }
                }
            }
        }
    }
}
