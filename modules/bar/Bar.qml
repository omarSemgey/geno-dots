import Quickshell
import QtQuick 6.10
import QtQuick.Layouts 6.10
import "../.."

Item {
    id: root

    property var screen
    property var barWindow

    readonly property real popupReservedHeight: Math.max(Appearance.ui.panel.networkImplicitHeight, Appearance.ui.panel.bluetoothImplicitHeight, Appearance.ui.panel.kdeconnectImplicitHeight) + pcfg.hostPadding
    readonly property alias inputMaskItem: inputMask

    readonly property var cfg: Config
    readonly property var bcfg: cfg.bar
    readonly property var icfg: bcfg.islands
    readonly property var pcfg: bcfg.popup
    property var colors: ServiceColors

    // Only the mapping from the service's anchor name to a local item stays in
    // the view; the decision itself belongs to ServiceBar.
    function popupAnchorItem() {
        const target = ServiceBar.popupAnchorTarget(ServiceBar.activePopup);
        if (target === "connectivity")
            return connectivityPill;
        if (target === "power")
            return powerPill;
        return rightPills;
    }

    Item {
        id: barContainer
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.leftMargin: bcfg.layout.containerMarginH
        anchors.rightMargin: bcfg.layout.containerMarginH
        anchors.topMargin: bcfg.layout.containerMarginTop
        height: bcfg.height - bcfg.layout.containerHeightOffset

        ComponentAuroraSurface {
            id: leftModule
            colors: root.colors

            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter

            height: icfg.leftHeight
            width: leftContent.implicitWidth + icfg.leftPaddingH

            radius: icfg.leftRadius

            color: colors.surfaceContainerHigh

            strokeColor: colors.outlineVariant
            borderWidth: icfg.borderWidth

            accentColor: colors.primary

            elevation: icfg.elevation

            Behavior on color {
                ColorAnimation {
                    duration: ComponentMaterial3Anim.presets.spatial.duration
                    easing.type: ComponentMaterial3Anim.presets.standard.easing
                }
            }

            Behavior on width {
                NumberAnimation {
                    duration: ComponentMaterial3Anim.feature.workspace
                    easing.type: ComponentMaterial3Anim.presets.standard.easing
                }
            }

            RowLayout {
                id: leftContent

                anchors.centerIn: parent

                spacing: icfg.leftContentSpacing

                Loader {
                    id: workspacesLoader

                    Layout.alignment: Qt.AlignVCenter

                    asynchronous: true

                    source: "components/Workspaces.qml"

                    Binding {
                        target: workspacesLoader.item

                        property: "screen"

                        value: root.screen

                        when: workspacesLoader.status === Loader.Ready && root.screen !== undefined

                        restoreMode: Binding.RestoreBinding
                    }
                }
            }
        }

        ComponentAuroraSurface {
            id: centerModule
            colors: root.colors
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: parent.verticalCenter
            height: icfg.centerHeight
            width: clockLoader.implicitWidth + icfg.centerPaddingH

            radius: icfg.centerRadius
            color: colors.surfaceContainerHighest
            strokeColor: colors.outlineVariant
            borderWidth: icfg.borderWidth
            accentColor: colors.primary
            elevation: icfg.centerElevation
            highlighted: true

            Behavior on color {
                ColorAnimation {
                    duration: ComponentMaterial3Anim.presets.spatial.duration
                    easing.type: ComponentMaterial3Anim.presets.standard.easing
                }
            }

            Loader {
                id: clockLoader
                anchors.centerIn: parent
                asynchronous: true
                source: "components/Clock.qml"
            }
        }

        Row {
            id: rightPills
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: icfg.spacing

            ComponentAuroraSurface {
                id: connectivityPill
                colors: root.colors
                height: icfg.rightHeight
                width: connectivityContent.implicitWidth + icfg.rightPillPadding
                radius: icfg.rightRadius
                color: colors.surfaceContainerHigh
                strokeColor: colors.outlineVariant
                borderWidth: icfg.borderWidth
                accentColor: colors.tertiary
                elevation: icfg.elevation

                Behavior on color {
                    ColorAnimation {
                        duration: ComponentMaterial3Anim.presets.emphasized.duration
                        easing.type: ComponentMaterial3Anim.presets.emphasized.easing
                    }
                }
                Behavior on width {
                    NumberAnimation {
                        duration: ComponentMaterial3Anim.presets.emphasized.duration
                        easing.type: ComponentMaterial3Anim.presets.standard.easing
                    }
                }

                Row {
                    id: connectivityContent
                    anchors.centerIn: parent
                    spacing: icfg.connectivitySpacing

                    Loader {
                        id: networkLoader
                        anchors.verticalCenter: parent.verticalCenter
                        asynchronous: true
                        source: "components/Network.qml"
                    }

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: icfg.pillDividerWidth
                        height: icfg.pillDividerHeight
                        radius: icfg.pillDividerRadius
                        color: Qt.rgba(colors.surfaceContent.r, colors.surfaceContent.g, colors.surfaceContent.b, Appearance.stateOpacity.focus)
                    }

                    Loader {
                        id: bluetoothLoader
                        anchors.verticalCenter: parent.verticalCenter
                        asynchronous: true
                        source: "components/Bluetooth.qml"
                    }

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: icfg.pillDividerWidth
                        height: icfg.pillDividerHeight
                        radius: icfg.pillDividerRadius
                        color: Qt.rgba(colors.surfaceContent.r, colors.surfaceContent.g, colors.surfaceContent.b, Appearance.stateOpacity.focus)
                    }

                    Loader {
                        id: kdeconnectLoader
                        anchors.verticalCenter: parent.verticalCenter
                        asynchronous: true
                        source: "components/KdeConnect.qml"
                    }
                }
            }

            ComponentAuroraSurface {
                id: audioPill
                colors: root.colors
                height: icfg.rightHeight
                width: audioContent.implicitWidth + icfg.rightPillPadding
                radius: icfg.rightRadius
                color: colors.surfaceContainerHigh
                strokeColor: colors.outlineVariant
                borderWidth: icfg.borderWidth
                accentColor: colors.secondary
                elevation: icfg.elevation

                Behavior on color {
                    ColorAnimation {
                        duration: ComponentMaterial3Anim.presets.emphasized.duration
                        easing.type: ComponentMaterial3Anim.presets.emphasized.easing
                    }
                }
                Behavior on width {
                    NumberAnimation {
                        duration: ComponentMaterial3Anim.presets.emphasized.duration
                        easing.type: ComponentMaterial3Anim.presets.standard.easing
                    }
                }

                Row {
                    id: audioContent
                    anchors.centerIn: parent
                    spacing: icfg.audioSpacing

                    Loader {
                        id: brightnessLoader
                        anchors.verticalCenter: parent.verticalCenter
                        asynchronous: true
                        source: "components/Brightness.qml"

                        Binding {
                            target: brightnessLoader.item
                            property: "barWindow"
                            value: root.barWindow
                            when: brightnessLoader.status === Loader.Ready && root.barWindow !== undefined
                            restoreMode: Binding.RestoreBinding
                        }

                        Binding {
                            target: brightnessLoader.item
                            property: "screenName"
                            value: root.screen?.name ?? ""
                            when: brightnessLoader.status === Loader.Ready
                            restoreMode: Binding.RestoreBinding
                        }
                    }

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: icfg.pillDividerWidth
                        height: icfg.pillDividerHeightTall
                        radius: icfg.pillDividerRadius
                        color: Qt.rgba(colors.surfaceContent.r, colors.surfaceContent.g, colors.surfaceContent.b, Appearance.stateOpacity.focus)
                    }

                    Loader {
                        id: volumeLoader
                        anchors.verticalCenter: parent.verticalCenter
                        asynchronous: true
                        source: "components/Volume.qml"

                        Binding {
                            target: volumeLoader.item
                            property: "barWindow"
                            value: root.barWindow
                            when: volumeLoader.status === Loader.Ready && root.barWindow !== undefined
                            restoreMode: Binding.RestoreBinding
                        }
                    }

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: icfg.pillDividerWidth
                        height: icfg.pillDividerHeightTall
                        radius: icfg.pillDividerRadius
                        color: Qt.rgba(colors.surfaceContent.r, colors.surfaceContent.g, colors.surfaceContent.b, Appearance.stateOpacity.focus)
                    }

                    Loader {
                        id: micLoader
                        anchors.verticalCenter: parent.verticalCenter
                        asynchronous: true
                        source: "components/Mic.qml"

                        Binding {
                            target: micLoader.item
                            property: "barWindow"
                            value: root.barWindow
                            when: micLoader.status === Loader.Ready && root.barWindow !== undefined
                            restoreMode: Binding.RestoreBinding
                        }
                    }
                }
            }

            ComponentAuroraSurface {
                id: powerPill
                colors: root.colors
                height: icfg.rightHeight
                width: powerContent.implicitWidth + icfg.rightPillPadding
                radius: icfg.rightRadius
                color: colors.surfaceContainerHigh
                strokeColor: colors.outlineVariant
                borderWidth: icfg.borderWidth
                accentColor: colors.primary
                elevation: icfg.elevation

                Behavior on color {
                    ColorAnimation {
                        duration: ComponentMaterial3Anim.presets.emphasized.duration
                        easing.type: ComponentMaterial3Anim.presets.emphasized.easing
                    }
                }
                Behavior on width {
                    NumberAnimation {
                        duration: ComponentMaterial3Anim.presets.emphasized.duration
                        easing.type: ComponentMaterial3Anim.presets.standard.easing
                    }
                }

                Row {
                    id: powerContent
                    anchors.centerIn: parent
                    spacing: icfg.powerSpacing

                    Loader {
                        id: batteryLoader
                        anchors.verticalCenter: parent.verticalCenter
                        asynchronous: true
                        source: "components/Battery.qml"
                    }

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: icfg.pillDividerWidth
                        height: icfg.pillDividerHeightTall
                        radius: icfg.pillDividerRadius
                        color: Qt.rgba(colors.surfaceContent.r, colors.surfaceContent.g, colors.surfaceContent.b, Appearance.stateOpacity.focus)
                    }

                    Loader {
                        id: languageLoader
                        anchors.verticalCenter: parent.verticalCenter
                        asynchronous: true
                        source: "components/Language.qml"
                    }

                    RowLayout {
                        id: systemTrayContainer
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: icfg.powerSpacing

                        Rectangle {
                            visible: systemTrayLoader.visible
                            Layout.alignment: Qt.AlignVCenter
                            width: icfg.pillDividerWidth
                            height: icfg.pillDividerHeightTall
                            radius: icfg.pillDividerRadius
                            color: Qt.rgba(colors.surfaceContent.r, colors.surfaceContent.g, colors.surfaceContent.b, Appearance.stateOpacity.focus)
                        }

                        Loader {
                            id: systemTrayLoader
                            asynchronous: true
                            source: "components/SystemTray.qml"
                            visible: item?.hasItems ?? false

                            Binding {
                                target: systemTrayLoader.item
                                property: "barWindow"
                                value: root.barWindow
                                when: systemTrayLoader.status === Loader.Ready
                            }
                        }
                    }
                }
            }
        }

        ComponentAuroraSurface {
            id: mediaModule
            colors: root.colors
            anchors.left: leftModule.right
            anchors.leftMargin: icfg.mediaMarginLeft
            anchors.verticalCenter: parent.verticalCenter
            height: icfg.mediaHeight
            width: mediaPlayerLoader.implicitWidth + icfg.mediaPaddingH

            radius: icfg.mediaRadius
            color: colors.surfaceContainerHigh
            strokeColor: colors.outlineVariant
            borderWidth: icfg.borderWidth
            accentColor: colors.secondary
            elevation: icfg.elevation

            clip: false

            Behavior on width {
                NumberAnimation {
                    duration: ComponentMaterial3Anim.presets.spatial.duration
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: ComponentMaterial3Anim.presets.emphasized.curve
                }
            }

            Loader {
                id: mediaPlayerLoader
                anchors.centerIn: parent
                asynchronous: true
                source: "components/MediaPlayer.qml"

                Binding {
                    target: mediaPlayerLoader.item
                    property: "barWindow"
                    value: root.barWindow
                    when: mediaPlayerLoader.status === Loader.Ready && root.barWindow !== undefined
                    restoreMode: Binding.RestoreBinding
                }

                Binding {
                    target: mediaPlayerLoader.item
                    property: "mediaPopup"
                    value: null
                    when: mediaPlayerLoader.status === Loader.Ready
                    restoreMode: Binding.RestoreBinding
                }
            }
        }
    }

    Item {
        id: popupHost
        anchors.top: barContainer.bottom
        anchors.topMargin: pcfg.hostTopMargin
        anchors.left: parent.left
        anchors.right: parent.right
        height: ServiceBar.hasPopup ? popupContentWrapper.height + pcfg.hostPadding : 0
        clip: true

        Behavior on height {
            NumberAnimation {
                duration: ComponentMaterial3Anim.feature.barPopupOpen
                easing.type: ComponentMaterial3Anim.presets.standard.easing
            }
        }

        Connections {
            target: ServiceBar

            function onHasPopupChanged() {
                if (ServiceBar.hasPopup)
                    popupCloseAnimation.stop();
            }

            function onPopupClosingChanged() {
                if (ServiceBar.popupClosing) {
                    popupCloseAnimation.generation = ServiceBar.popupGeneration;
                    popupCloseAnimation.restart();
                }
            }
        }

        MouseArea {
            anchors.fill: parent
            visible: ServiceBar.hasPopup
            onClicked: ServiceBar.closePopup()
        }

        Item {
            id: popupContentWrapper
            y: pcfg.contentOffsetY
            x: {
                const w = width;
                const hostPadding = pcfg.hostPadding;
                const anchor = popupAnchorItem();

                if (anchor) {
                    const centerInHost = anchor.mapToItem(popupHost, anchor.width / 2, anchor.height).x;
                    return Math.max(hostPadding, Math.min(popupHost.width - w - hostPadding, centerInHost - (w / 2)));
                }

                return Math.max(hostPadding, popupHost.width - w - hostPadding);
            }
            width: ServiceBar.activePopup === "network" ? pcfg.networkWidth : ServiceBar.activePopup === "kdeconnect" ? pcfg.kdeconnectWidth : pcfg.defaultWidth
            height: {
                if (btPanelLoader.active && btPanelLoader.item)
                    return btPanelLoader.item.implicitHeight;
                if (netPanelLoader.active && netPanelLoader.item)
                    return netPanelLoader.item.implicitHeight;
                if (kdcPanelLoader.active && kdcPanelLoader.item)
                    return kdcPanelLoader.item.implicitHeight;
                return 0;
            }

            scale: ServiceBar.popupClosing ? 0.92 : 1.0
            opacity: ServiceBar.popupClosing ? 0 : 1
            transformOrigin: Item.TopRight

            Behavior on scale {
                NumberAnimation {
                    duration: ComponentMaterial3Anim.feature.barPopupScale
                    easing.type: ServiceBar.popupClosing ? ComponentMaterial3Anim.presets.spatial.exitEasing : ComponentMaterial3Anim.presets.emphasized.easing
                    easing.overshoot: 1.1
                }
            }

            Behavior on opacity {
                NumberAnimation {
                    duration: ComponentMaterial3Anim.feature.barPopupOpacity
                    easing.type: ComponentMaterial3Anim.presets.standard.easing
                }
            }

            SequentialAnimation {
                id: popupCloseAnimation
                property int generation: 0

                PauseAnimation {
                    duration: ComponentMaterial3Anim.feature.barPopupPause
                }

                ScriptAction {
                    script: {
                        if (popupCloseAnimation.generation !== ServiceBar.popupGeneration)
                            return;
                        ServiceBar.finishClose();
                    }
                }
            }

            HoverHandler {
                onHoveredChanged: ServiceBar.setMouseInside(hovered)
            }

            Loader {
                id: btPanelLoader
                anchors.fill: parent
                active: ServiceBar.activePopup === "bluetooth"
                source: "components/BluetoothPanel.qml"

                onLoaded: item.forceActiveFocus()

                Connections {
                    target: btPanelLoader.item
                    function onCloseRequested() {
                        ServiceBar.closePopup();
                    }
                }
            }

            Loader {
                id: netPanelLoader
                anchors.fill: parent
                active: ServiceBar.activePopup === "network"
                source: "components/NetworkPanel.qml"

                onLoaded: item.forceActiveFocus()

                Connections {
                    target: netPanelLoader.item
                    function onCloseRequested() {
                        ServiceBar.closePopup();
                    }
                }
            }

            Loader {
                id: kdcPanelLoader
                anchors.fill: parent
                active: ServiceBar.activePopup === "kdeconnect"
                source: "components/KdeConnectPanel.qml"

                onLoaded: item.forceActiveFocus()

                Connections {
                    target: kdcPanelLoader.item
                    function onCloseRequested() {
                        ServiceBar.closePopup();
                    }
                }
            }
        }
    }

    // The bar window never resizes (that makes the compositor shift it around).
    // This item defines the live input region: the bar itself, plus the popup
    // area only while a popup is open.
    Rectangle {
        id: inputMask
        anchors {
            left: parent.left
            right: parent.right
            top: parent.top
        }
        height: cfg.bar.height + (ServiceBar.hasPopup ? popupReservedHeight : 0)
        color: "transparent"
        z: -1
    }

    // Forward the (possibly preview) palette into every loaded module.
    Binding {
        target: workspacesLoader.item
        property: "colors"
        value: root.colors
        when: workspacesLoader.status === Loader.Ready
    }
    Binding {
        target: clockLoader.item
        property: "colors"
        value: root.colors
        when: clockLoader.status === Loader.Ready
    }
    Binding {
        target: networkLoader.item
        property: "colors"
        value: root.colors
        when: networkLoader.status === Loader.Ready
    }
    Binding {
        target: bluetoothLoader.item
        property: "colors"
        value: root.colors
        when: bluetoothLoader.status === Loader.Ready
    }
    Binding {
        target: brightnessLoader.item
        property: "colors"
        value: root.colors
        when: brightnessLoader.status === Loader.Ready
    }
    Binding {
        target: volumeLoader.item
        property: "colors"
        value: root.colors
        when: volumeLoader.status === Loader.Ready
    }
    Binding {
        target: micLoader.item
        property: "colors"
        value: root.colors
        when: micLoader.status === Loader.Ready
    }
    Binding {
        target: batteryLoader.item
        property: "colors"
        value: root.colors
        when: batteryLoader.status === Loader.Ready
    }
    Binding {
        target: languageLoader.item
        property: "colors"
        value: root.colors
        when: languageLoader.status === Loader.Ready
    }
    Binding {
        target: systemTrayLoader.item
        property: "colors"
        value: root.colors
        when: systemTrayLoader.status === Loader.Ready
    }
    Binding {
        target: mediaPlayerLoader.item
        property: "colors"
        value: root.colors
        when: mediaPlayerLoader.status === Loader.Ready
    }
    Binding {
        target: kdeconnectLoader.item
        property: "colors"
        value: root.colors
        when: kdeconnectLoader.status === Loader.Ready
    }
    Binding {
        target: btPanelLoader.item
        property: "colors"
        value: root.colors
        when: btPanelLoader.status === Loader.Ready
    }
    Binding {
        target: netPanelLoader.item
        property: "colors"
        value: root.colors
        when: netPanelLoader.status === Loader.Ready
    }
    Binding {
        target: kdcPanelLoader.item
        property: "colors"
        value: root.colors
        when: kdcPanelLoader.status === Loader.Ready
    }
}
