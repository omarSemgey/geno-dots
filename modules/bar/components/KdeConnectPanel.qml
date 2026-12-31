import QtQuick 6.10
import QtQuick.Layouts 6.10
import "../../.."

FocusScope {
    id: popupPanel

    signal closeRequested

    readonly property var cfg: Config
    readonly property var pcfg: Appearance.ui.panel
    readonly property var kcfg: cfg.bar.kdeconnectPanel
    readonly property var kdc: ServiceKdeConnect
    property var colors: ServiceColors

    readonly property var device: kdc.selectedDevice
    readonly property var paired: kdc.pairedDevices
    readonly property var nearby: kdc.nearbyDevices
    readonly property bool hasDevice: device !== null
    readonly property bool canAct: hasDevice && device.reachable
    readonly property bool emptyView: !kdc.daemonUp || (paired.length === 0 && nearby.length === 0)
    readonly property int battery: hasDevice ? device.battery : -1
    readonly property bool charging: hasDevice && device.charging
    readonly property bool lowBattery: battery >= 0 && !charging && battery <= kcfg.lowBatteryPercent
    readonly property string netType: hasDevice ? device.netType : ""
    readonly property int netStrength: hasDevice ? device.netStrength : -1
    readonly property bool hasStats: canAct && (battery >= 0 || netType !== "")
    readonly property string feedback: hasDevice ? kdc.feedbackFor(device.id) : ""

    readonly property color surface: colors.surface
    readonly property color surfaceContainer: colors.surfaceContainer
    readonly property color surfaceContainerHigh: colors.surfaceContainerHigh
    readonly property color primary: colors.primary
    readonly property color error: colors.error
    readonly property color surfaceContent: colors.surfaceContent
    readonly property color surfaceVariantContent: colors.surfaceVariantContent

    // Unpairing needs a second click inside this window. It stays inline: no dialog.
    property bool confirmUnpair: false

    readonly property var actions: [
        {
            icon: "󰥒",
            label: "Ring phone",
            action: "ring"
        },
        {
            icon: "󰡰",
            label: "Browse files",
            action: "browse"
        }
    ]

    function alpha(c, a) {
        return Qt.rgba(c.r, c.g, c.b, a);
    }

    function runAction(action) {
        if (!hasDevice)
            return;
        if (action === "ring")
            kdc.ring(device);
        else if (action === "browse")
            kdc.browse(device);
    }

    function unpairClicked() {
        if (!hasDevice)
            return;
        if (confirmUnpair) {
            confirmUnpair = false;
            confirmTimer.stop();
            kdc.unpair(device);
        } else {
            confirmUnpair = true;
            confirmTimer.restart();
        }
    }

    implicitWidth: cfg.bar.popup.kdeconnectWidth
    implicitHeight: contentColumn.implicitHeight + pcfg.padding * 2
    focus: true

    Keys.onEscapePressed: event => {
        closeRequested();
        event.accepted = true;
    }

    onDeviceChanged: {
        confirmUnpair = false;
        confirmTimer.stop();
    }

    Timer {
        id: confirmTimer
        interval: kcfg.confirmMs
        onTriggered: popupPanel.confirmUnpair = false
    }

    // Round icon button used for the small trailing actions.
    component IconButton: Rectangle {
        id: btn

        property string icon
        property color iconColor: popupPanel.surfaceVariantContent
        property color fillColor: popupPanel.alpha(popupPanel.surfaceContent, 0)
        property bool spinning: false
        signal clicked

        Layout.alignment: Qt.AlignVCenter
        implicitWidth: popupPanel.pcfg.actionIconSize
        implicitHeight: popupPanel.pcfg.actionIconSize
        radius: popupPanel.pcfg.actionIconRadius
        color: btn.fillColor
        scale: btnArea.pressed ? 0.9 : 1.0

        Behavior on color {
            ColorAnimation {
                duration: ComponentMaterial3Anim.presets.micro.duration
                easing.type: ComponentMaterial3Anim.presets.micro.easing
            }
        }
        Behavior on scale {
            NumberAnimation {
                duration: ComponentMaterial3Anim.presets.standard.duration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: ComponentMaterial3Anim.presets.emphasized.curve
            }
        }

        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: popupPanel.surfaceContent
            opacity: btnArea.pressed ? Appearance.stateOpacity.pressed : btnArea.containsMouse ? Appearance.stateOpacity.hover : 0
            Behavior on opacity {
                NumberAnimation {
                    duration: ComponentMaterial3Anim.presets.quick.duration
                    easing.type: ComponentMaterial3Anim.presets.quick.easing
                }
            }
        }

        Text {
            id: btnIcon
            anchors.centerIn: parent
            text: btn.icon
            font.family: Appearance.materialIconFont
            font.pixelSize: popupPanel.pcfg.itemTitleSize
            color: btn.iconColor

            Behavior on color {
                ColorAnimation {
                    duration: ComponentMaterial3Anim.presets.quick.duration
                    easing.type: ComponentMaterial3Anim.presets.quick.easing
                }
            }

            RotationAnimation on rotation {
                running: ComponentMaterial3Anim.enabled && btn.spinning
                from: 0
                to: 360
                duration: ComponentMaterial3Anim.presets.continuous.duration + 100
                easing.type: ComponentMaterial3Anim.presets.continuous.easing
                loops: Animation.Infinite
                onRunningChanged: if (!running)
                    btnIcon.rotation = 0
            }
        }

        MouseArea {
            id: btnArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: btn.clicked()
        }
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

            // header: icon | title + device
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
                        text: "󰄡"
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
                        text: "KDE Connect"
                        font.family: Appearance.fontFamily
                        font.pixelSize: pcfg.headerTitleSize + 1
                        font.weight: Font.Bold
                        color: surfaceVariantContent
                        elide: Text.ElideRight
                    }

                    Text {
                        Layout.fillWidth: true
                        text: {
                            if (!kdc.daemonUp)
                                return "Not running";
                            if (hasDevice)
                                return device.name;
                            return nearby.length > 0 ? "New device nearby" : "No device paired";
                        }
                        font.family: Appearance.fontFamily
                        font.pixelSize: pcfg.itemSubtitleSize
                        color: canAct ? primary : surfaceVariantContent
                        elide: Text.ElideRight
                    }
                }
            }

            // device picker, only when more than one phone is paired
            RowLayout {
                visible: paired.length > 1
                Layout.fillWidth: true
                spacing: Appearance.space.compact

                Repeater {
                    model: popupPanel.paired

                    delegate: Rectangle {
                        id: chip

                        required property var modelData
                        readonly property bool current: popupPanel.hasDevice && modelData.id === popupPanel.device.id

                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        Layout.preferredHeight: kcfg.chipHeight
                        radius: height / 2
                        color: current ? popupPanel.alpha(primary, Appearance.stateOpacity.accentContainer) : surfaceContainer
                        Behavior on color {
                            ColorAnimation {
                                duration: ComponentMaterial3Anim.presets.quick.duration
                                easing.type: ComponentMaterial3Anim.presets.quick.easing
                            }
                        }

                        Rectangle {
                            anchors.fill: parent
                            radius: parent.radius
                            color: surfaceContent
                            opacity: chipArea.pressed ? Appearance.stateOpacity.pressed : chipArea.containsMouse ? Appearance.stateOpacity.hover : 0
                            Behavior on opacity {
                                NumberAnimation {
                                    duration: ComponentMaterial3Anim.presets.quick.duration
                                    easing.type: ComponentMaterial3Anim.presets.quick.easing
                                }
                            }
                        }

                        Text {
                            anchors.fill: parent
                            anchors.leftMargin: pcfg.itemPadding
                            anchors.rightMargin: pcfg.itemPadding
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                            text: chip.modelData.name
                            font.family: Appearance.fontFamily
                            font.pixelSize: pcfg.actionButtonFontSize
                            font.weight: Font.Medium
                            color: chip.current ? primary : surfaceVariantContent
                            opacity: chip.modelData.reachable ? 1.0 : Appearance.stateOpacity.soft
                            elide: Text.ElideRight

                            Behavior on color {
                                ColorAnimation {
                                    duration: ComponentMaterial3Anim.presets.quick.duration
                                    easing.type: ComponentMaterial3Anim.presets.quick.easing
                                }
                            }
                        }

                        MouseArea {
                            id: chipArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: kdc.select(chip.modelData.id)
                        }
                    }
                }
            }

            // the selected device (identity, battery, signal), or the empty / not-running state
            Rectangle {
                id: deviceCard
                visible: hasDevice || emptyView
                Layout.fillWidth: true
                Layout.preferredHeight: hasDevice ? deviceColumn.implicitHeight + kcfg.cardPadding * 2 : kcfg.emptyStateHeight
                Behavior on Layout.preferredHeight {
                    NumberAnimation {
                        duration: ComponentMaterial3Anim.presets.standard.duration
                        easing.type: ComponentMaterial3Anim.presets.standard.easing
                    }
                }
                radius: Appearance.shape.panel
                color: surfaceContainerHigh
                clip: true

                ColumnLayout {
                    id: deviceColumn
                    visible: hasDevice
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: kcfg.cardPadding
                    spacing: pcfg.contentSpacing

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: pcfg.contentSpacing

                        Rectangle {
                            Layout.preferredWidth: kcfg.deviceIconBox
                            Layout.preferredHeight: kcfg.deviceIconBox
                            Layout.alignment: Qt.AlignVCenter
                            radius: pcfg.itemRadius
                            color: canAct ? Qt.rgba(primary.r, primary.g, primary.b, Appearance.stateOpacity.accentContainer) : popupPanel.alpha(surfaceContent, Appearance.stateOpacity.focus)
                            Behavior on color {
                                ColorAnimation {
                                    duration: ComponentMaterial3Anim.presets.quick.duration
                                    easing.type: ComponentMaterial3Anim.presets.quick.easing
                                }
                            }

                            Text {
                                anchors.centerIn: parent
                                text: hasDevice ? kdc.typeIcon(device.type) : ""
                                font.family: Appearance.materialIconFont
                                font.pixelSize: kcfg.deviceIconSize
                                color: canAct ? primary : surfaceVariantContent
                                Behavior on color {
                                    ColorAnimation {
                                        duration: ComponentMaterial3Anim.presets.quick.duration
                                        easing.type: ComponentMaterial3Anim.presets.quick.easing
                                    }
                                }
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignVCenter
                            spacing: pcfg.microSpacing

                            Text {
                                Layout.fillWidth: true
                                text: hasDevice ? device.name : ""
                                font.family: Appearance.fontFamily
                                font.pixelSize: pcfg.actionButtonFontSize + 2
                                font.weight: Font.Medium
                                color: surfaceVariantContent
                                elide: Text.ElideRight
                            }

                            Text {
                                Layout.fillWidth: true
                                text: popupPanel.feedback !== "" ? popupPanel.feedback : (hasDevice ? kdc.statusOf(device) : "")
                                font.family: Appearance.fontFamily
                                font.pixelSize: pcfg.itemSubtitleSize - 1
                                color: popupPanel.feedback !== "" || canAct ? primary : surfaceVariantContent
                                elide: Text.ElideRight
                                Behavior on color {
                                    ColorAnimation {
                                        duration: ComponentMaterial3Anim.presets.quick.duration
                                        easing.type: ComponentMaterial3Anim.presets.quick.easing
                                    }
                                }
                            }
                        }

                        IconButton {
                            icon: "󰌸"
                            iconColor: confirmUnpair ? error : surfaceVariantContent
                            fillColor: confirmUnpair ? popupPanel.alpha(error, Appearance.stateOpacity.accentContainer) : popupPanel.alpha(error, 0)
                            onClicked: popupPanel.unpairClicked()
                        }
                    }

                    // battery and mobile signal, only what the phone actually reports
                    RowLayout {
                        visible: hasStats
                        Layout.fillWidth: true
                        spacing: Appearance.space.tiny

                        Text {
                            visible: battery >= 0
                            text: kdc.batteryIcon(battery, charging)
                            font.family: Appearance.materialIconFont
                            font.pixelSize: kcfg.statIconSize
                            color: lowBattery ? error : charging ? primary : surfaceVariantContent
                        }

                        Text {
                            visible: battery >= 0
                            text: charging ? battery + "% · Charging" : battery + "%"
                            font.family: Appearance.fontFamily
                            font.pixelSize: kcfg.statTextSize
                            font.weight: Font.Medium
                            color: lowBattery ? error : surfaceVariantContent
                        }

                        Item {
                            Layout.fillWidth: true
                        }

                        Text {
                            visible: netType !== ""
                            text: kdc.signalIcon(netStrength)
                            font.family: Appearance.materialIconFont
                            font.pixelSize: kcfg.statIconSize
                            color: surfaceVariantContent
                        }

                        Text {
                            visible: netType !== ""
                            text: netType
                            font.family: Appearance.fontFamily
                            font.pixelSize: kcfg.statTextSize
                            font.weight: Font.Medium
                            color: surfaceVariantContent
                        }
                    }

                    Rectangle {
                        visible: canAct && battery >= 0
                        Layout.fillWidth: true
                        Layout.preferredHeight: kcfg.batteryBarHeight
                        radius: height / 2
                        color: popupPanel.alpha(surfaceContent, Appearance.stateOpacity.focus)

                        Rectangle {
                            height: parent.height
                            width: parent.width * Math.max(0, Math.min(100, battery)) / 100
                            radius: height / 2
                            color: lowBattery ? error : primary
                            Behavior on width {
                                NumberAnimation {
                                    duration: ComponentMaterial3Anim.presets.emphasized.duration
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
                    }

                    // Ring and Browse live inside the card, so it reads as one device container
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Appearance.space.compact

                        Repeater {
                            model: popupPanel.actions

                            delegate: Rectangle {
                                id: actionButton

                                required property var modelData

                                Layout.fillWidth: true
                                Layout.preferredWidth: 1
                                Layout.preferredHeight: kcfg.actionHeight
                                radius: pcfg.itemRadius
                                color: surfaceContainer
                                opacity: canAct ? 1.0 : Appearance.stateOpacity.disabled
                                Behavior on opacity {
                                    NumberAnimation {
                                        duration: ComponentMaterial3Anim.presets.quick.duration
                                        easing.type: ComponentMaterial3Anim.presets.quick.easing
                                    }
                                }
                                scale: actionArea.pressed ? 0.97 : 1.0
                                Behavior on scale {
                                    NumberAnimation {
                                        duration: ComponentMaterial3Anim.presets.standard.duration
                                        easing.type: Easing.BezierSpline
                                        easing.bezierCurve: ComponentMaterial3Anim.presets.emphasized.curve
                                    }
                                }

                                Rectangle {
                                    anchors.fill: parent
                                    radius: parent.radius
                                    color: surfaceContent
                                    opacity: actionArea.pressed ? Appearance.stateOpacity.pressed : actionArea.containsMouse ? Appearance.stateOpacity.hover : 0
                                    Behavior on opacity {
                                        NumberAnimation {
                                            duration: ComponentMaterial3Anim.presets.quick.duration
                                            easing.type: ComponentMaterial3Anim.presets.quick.easing
                                        }
                                    }
                                }

                                RowLayout {
                                    anchors.centerIn: parent
                                    spacing: Appearance.space.compact

                                    Text {
                                        text: actionButton.modelData.icon
                                        font.family: Appearance.materialIconFont
                                        font.pixelSize: Appearance.typography.bodyLarge.size
                                        color: actionArea.containsMouse ? primary : surfaceVariantContent
                                        Behavior on color {
                                            ColorAnimation {
                                                duration: ComponentMaterial3Anim.presets.quick.duration
                                                easing.type: ComponentMaterial3Anim.presets.quick.easing
                                            }
                                        }
                                    }

                                    Text {
                                        text: actionButton.modelData.label
                                        font.family: Appearance.fontFamily
                                        font.pixelSize: pcfg.actionButtonFontSize
                                        font.weight: Font.Medium
                                        color: surfaceVariantContent
                                    }
                                }

                                MouseArea {
                                    id: actionArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    enabled: canAct
                                    onClicked: popupPanel.runAction(actionButton.modelData.action)
                                }
                            }
                        }
                    }
                }

                ColumnLayout {
                    visible: !hasDevice
                    anchors.centerIn: parent
                    spacing: Appearance.space.compact

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: "󰥐"
                        font.family: Appearance.materialIconFont
                        font.pixelSize: pcfg.emptyIconSize - 4
                        color: Qt.rgba(surfaceContent.r, surfaceContent.g, surfaceContent.b, Appearance.stateOpacity.border)
                    }

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: kdc.daemonUp ? "No devices found" : "KDE Connect isn't running"
                        font.family: Appearance.fontFamily
                        font.pixelSize: pcfg.emptySubtitleSize + 1
                        color: surfaceVariantContent
                    }

                    Text {
                        visible: kdc.daemonUp
                        Layout.alignment: Qt.AlignHCenter
                        text: "Open KDE Connect on your phone"
                        font.family: Appearance.fontFamily
                        font.pixelSize: pcfg.itemSubtitleSize - 1
                        color: Qt.rgba(surfaceVariantContent.r, surfaceVariantContent.g, surfaceVariantContent.b, Appearance.stateOpacity.soft)
                    }
                }
            }

            // devices that are not paired yet (new phones, or a pairing request)
            Rectangle {
                id: nearbyCard
                visible: nearby.length > 0
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(nearbyList.contentHeight + cfg.bar.bluetoothPanel.listExtra, kcfg.nearbyMaxHeight)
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
                    id: nearbyList
                    anchors.fill: parent
                    anchors.margins: cfg.bar.bluetoothPanel.listPadding
                    spacing: pcfg.listSpacing - 2
                    model: popupPanel.nearby
                    clip: true

                    delegate: Rectangle {
                        id: nearbyItem

                        required property var modelData
                        readonly property bool requested: modelData.pairRequestedByPeer

                        width: nearbyList.width
                        height: pcfg.itemActionHeight
                        radius: pcfg.itemRadius
                        color: popupPanel.alpha(surfaceContent, 0)
                        Behavior on color {
                            ColorAnimation {
                                duration: ComponentMaterial3Anim.presets.quick.duration
                                easing.type: ComponentMaterial3Anim.presets.quick.easing
                            }
                        }

                        Rectangle {
                            anchors.fill: parent
                            radius: parent.radius
                            color: surfaceContent
                            opacity: itemArea.pressed ? Appearance.stateOpacity.pressed : itemArea.containsMouse ? Appearance.stateOpacity.hover : 0
                            Behavior on opacity {
                                NumberAnimation {
                                    duration: ComponentMaterial3Anim.presets.quick.duration
                                    easing.type: ComponentMaterial3Anim.presets.quick.easing
                                }
                            }
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: pcfg.itemPadding
                            anchors.rightMargin: pcfg.itemPadding
                            spacing: pcfg.contentSpacing

                            Text {
                                text: kdc.typeIcon(nearbyItem.modelData.type)
                                font.family: Appearance.materialIconFont
                                font.pixelSize: pcfg.itemIconSize
                                color: nearbyItem.requested ? primary : surfaceVariantContent
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: pcfg.microSpacing

                                Text {
                                    Layout.fillWidth: true
                                    text: nearbyItem.modelData.name
                                    font.family: Appearance.fontFamily
                                    font.pixelSize: pcfg.actionButtonFontSize
                                    font.weight: Font.Medium
                                    color: surfaceVariantContent
                                    elide: Text.ElideRight
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: kdc.feedbackFor(nearbyItem.modelData.id) !== "" ? kdc.feedbackFor(nearbyItem.modelData.id) : kdc.statusOf(nearbyItem.modelData)
                                    font.family: Appearance.fontFamily
                                    font.pixelSize: pcfg.itemSubtitleSize - 1
                                    color: nearbyItem.requested ? primary : surfaceVariantContent
                                    elide: Text.ElideRight
                                }
                            }

                            IconButton {
                                visible: nearbyItem.requested
                                icon: "󰅖"
                                onClicked: kdc.rejectPairing(nearbyItem.modelData)
                            }

                            IconButton {
                                visible: nearbyItem.requested
                                icon: "󰄬"
                                iconColor: primary
                                fillColor: popupPanel.alpha(primary, Appearance.stateOpacity.accentContainer)
                                onClicked: kdc.acceptPairing(nearbyItem.modelData)
                            }

                            IconButton {
                                visible: !nearbyItem.requested && !nearbyItem.modelData.pairRequested
                                icon: "󰲔"
                                onClicked: kdc.pair(nearbyItem.modelData)
                            }

                            IconButton {
                                visible: !nearbyItem.requested && nearbyItem.modelData.pairRequested
                                icon: "󰑓"
                                spinning: true
                                iconColor: primary
                                onClicked: kdc.rejectPairing(nearbyItem.modelData)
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
            }

            // same scan button as the bluetooth panel, only while nothing is paired
            Rectangle {
                visible: paired.length === 0
                Layout.fillWidth: true
                Layout.preferredHeight: pcfg.actionButtonHeight
                radius: pcfg.itemRadius
                color: surfaceContainer
                scale: scanArea.pressed ? 0.97 : 1.0
                Behavior on scale {
                    NumberAnimation {
                        duration: ComponentMaterial3Anim.presets.standard.duration
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: ComponentMaterial3Anim.presets.emphasized.curve
                    }
                }

                Rectangle {
                    anchors.fill: parent
                    radius: parent.radius
                    color: surfaceContent
                    opacity: scanArea.pressed ? Appearance.stateOpacity.pressed : scanArea.containsMouse ? Appearance.stateOpacity.hover : 0
                    Behavior on opacity {
                        NumberAnimation {
                            duration: ComponentMaterial3Anim.presets.quick.duration
                            easing.type: ComponentMaterial3Anim.presets.quick.easing
                        }
                    }
                }

                RowLayout {
                    anchors.centerIn: parent
                    spacing: Appearance.space.compact

                    Text {
                        id: scanIcon
                        text: kdc.refreshing ? "󰑐" : "󰑓"
                        font.family: Appearance.materialIconFont
                        font.pixelSize: Appearance.typography.bodyLarge.size
                        color: kdc.refreshing ? primary : surfaceVariantContent
                        Behavior on color {
                            ColorAnimation {
                                duration: ComponentMaterial3Anim.presets.quick.duration
                                easing.type: ComponentMaterial3Anim.presets.quick.easing
                            }
                        }

                        RotationAnimation on rotation {
                            running: ComponentMaterial3Anim.enabled && kdc.refreshing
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
                        text: kdc.refreshing ? "Scanning..." : "Scan for devices"
                        font.family: Appearance.fontFamily
                        font.pixelSize: pcfg.actionButtonFontSize
                        font.weight: Font.Medium
                        color: surfaceVariantContent
                    }
                }

                MouseArea {
                    id: scanArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: kdc.rescan()
                }
            }
        }

        // The bottom padding is the settings hit target. Keeping it outside
        // the column means no invisible row reserves height below the content.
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
                kdc.openSettings();
                popupPanel.closeRequested();
            }
        }
    }
}
