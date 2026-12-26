import QtQuick 6.10
import QtQuick.Layouts 6.10
import "../../.."

Item {
    id: root

    property var colors: ServiceColors
    readonly property var cfg: Config
    readonly property var audio: ServiceAudio
    readonly property var controlCenter: ServiceControlCenter
    property string label: "Audio Output"
    property bool active: expanded
    readonly property bool expanded: controlCenter.audioOutputMenuExpanded

    property color activeColor: colors.primary
    property color textColor: colors.surfaceContent

    readonly property var sinks: audio.sinks
    readonly property var current: audio.current

    readonly property bool hasExtra: audio.hasExtra

    readonly property string subLabel: current ? current.description : "No output"
    readonly property string icon: iconFor(current)

    function iconFor(node) {
        const kind = audio.kindOf(node);
        if (kind === "bluetooth")
            return "󰂯";
        if (kind === "usb")
            return "󰕓";
        return "󰕾";
    }

    function isCurrent(node) {
        return audio.isCurrent(node);
    }

    visible: hasExtra
    onHasExtraChanged: if (!hasExtra)
        controlCenter.closeAudioOutputMenu()

    Layout.fillWidth: true
    implicitHeight: expanded ? cfg.ui.controlCenter.menuExpandedHeight : cfg.ui.controlCenter.menuSelectorHeight

    Behavior on implicitHeight {
        NumberAnimation {
            duration: ComponentMaterial3Anim.duration.slow
            easing.type: Easing.BezierSpline
            easing.bezierCurve: ComponentMaterial3Anim.curve.emphasized
        }
    }

    Rectangle {
        id: bg
        anchors.fill: parent
        radius: cfg.ui.controlCenter.cardRadius + cfg.ui.controlCenter.cardRadiusOffset
        color: root.active ? Qt.rgba(root.activeColor.r, root.activeColor.g, root.activeColor.b, cfg.stateOpacity.accentContainer) : Qt.rgba(root.textColor.r, root.textColor.g, root.textColor.b, cfg.stateOpacity.indicator)

        Behavior on color {
            ColorAnimation {
                duration: ComponentMaterial3Anim.duration.slow
                easing.type: Easing.BezierSpline
                easing.bezierCurve: ComponentMaterial3Anim.curve.standard
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: bg.radius
        color: root.textColor
        opacity: mouseArea.pressed ? cfg.stateOpacity.pressed : mouseArea.containsMouse ? cfg.stateOpacity.hover : 0

        Behavior on opacity {
            NumberAnimation {
                duration: ComponentMaterial3Anim.duration.fast
            }
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: controlCenter.toggleAudioOutputMenu()
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.leftMargin: cfg.ui.controlCenter.menuMarginH
        anchors.rightMargin: cfg.ui.controlCenter.menuMarginH
        anchors.topMargin: root.expanded ? cfg.ui.controlCenter.menuMarginV : 0
        anchors.bottomMargin: root.expanded ? cfg.ui.controlCenter.menuMarginV : 0
        spacing: root.expanded ? cfg.ui.controlCenter.menuSpacing : 0

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.alignment: Qt.AlignVCenter
            spacing: cfg.ui.controlCenter.menuSelectorSpacing

            Rectangle {
                Layout.preferredWidth: cfg.ui.controlCenter.menuSelectorSize
                Layout.preferredHeight: cfg.ui.controlCenter.menuSelectorSize
                radius: root.active ? cfg.ui.controlCenter.menuSelectorActiveRadius : cfg.ui.controlCenter.menuSelectorSize / 2
                color: root.active ? root.activeColor : Qt.rgba(root.textColor.r, root.textColor.g, root.textColor.b, cfg.stateOpacity.hover)

                Behavior on radius {
                    NumberAnimation {
                        duration: ComponentMaterial3Anim.duration.gentle
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: ComponentMaterial3Anim.curve.standard
                    }
                }
                Behavior on color {
                    ColorAnimation {
                        duration: ComponentMaterial3Anim.duration.slow
                    }
                }

                Text {
                    anchors.centerIn: parent
                    text: root.icon
                    font.family: cfg.appearance.materialIconFont
                    font.pixelSize: cfg.ui.controlCenter.menuSelectorIconSize
                    color: root.active ? Qt.rgba(0, 0, 0, cfg.stateOpacity.onSurfaceStrong) : root.textColor
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                spacing: cfg.ui.controlCenter.menuSelectorTextSpacing

                Text {
                    Layout.fillWidth: true
                    text: root.label
                    font.family: cfg.fontFamily
                    font.pixelSize: cfg.ui.controlCenter.menuSelectorTitleSize
                    font.weight: Font.DemiBold
                    color: root.textColor
                    elide: Text.ElideRight
                    maximumLineCount: 1
                }

                Text {
                    Layout.fillWidth: true
                    text: root.subLabel
                    font.family: cfg.fontFamily
                    font.pixelSize: cfg.ui.controlCenter.menuSelectorSubtitleSize
                    color: root.active ? Qt.rgba(root.textColor.r, root.textColor.g, root.textColor.b, cfg.stateOpacity.onSurfaceStrong) : Qt.rgba(root.textColor.r, root.textColor.g, root.textColor.b, cfg.stateOpacity.medium)
                    elide: Text.ElideRight
                    maximumLineCount: 1
                }
            }

            Rectangle {
                Layout.preferredWidth: cfg.ui.controlCenter.menuOptionIconSize
                Layout.preferredHeight: Layout.preferredWidth
                radius: cfg.radius.s
                color: mixerArea.containsMouse ? Qt.rgba(root.textColor.r, root.textColor.g, root.textColor.b, cfg.stateOpacity.hover) : "transparent"

                MouseArea {
                    id: mixerArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: ServiceShellState.show("audiomixer")
                }
            }

            Text {
                text: root.expanded ? "󰅀" : "󰅂"
                font.family: cfg.appearance.materialIconFont
                font.pixelSize: cfg.ui.controlCenter.menuOptionIconSize
                color: root.textColor
            }
        }

        Item {
            Layout.fillWidth: true
            implicitHeight: root.expanded ? optionsColumn.implicitHeight : 0
            clip: true

            Behavior on implicitHeight {
                NumberAnimation {
                    duration: ComponentMaterial3Anim.duration.slow
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: ComponentMaterial3Anim.curve.emphasized
                }
            }

            Column {
                id: optionsColumn
                width: parent.width
                spacing: cfg.spacing.small

                Repeater {
                    model: root.sinks

                    delegate: Rectangle {
                        required property var modelData

                        width: optionsColumn.width
                        height: cfg.ui.controlCenter.menuOptionHeight
                        radius: cfg.radius.l
                        color: root.isCurrent(modelData) ? Qt.rgba(root.activeColor.r, root.activeColor.g, root.activeColor.b, cfg.stateOpacity.selected) : "transparent"

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: cfg.ui.controlCenter.menuRowMarginH
                            anchors.rightMargin: cfg.ui.controlCenter.menuRowMarginH
                            spacing: cfg.ui.controlCenter.menuOptionSpacing

                            Text {
                                text: root.isCurrent(modelData) ? "󰄬" : "󰄰"
                                font.family: cfg.appearance.materialIconFont
                                font.pixelSize: cfg.ui.controlCenter.menuOptionIconSize
                                color: root.activeColor
                            }

                            Text {
                                Layout.fillWidth: true
                                text: modelData.description
                                font.family: cfg.fontFamily
                                font.pixelSize: cfg.ui.controlCenter.menuOptionTextSize
                                color: root.textColor
                                elide: Text.ElideRight
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                audio.setDefaultSink(modelData);
                                controlCenter.closeAudioOutputMenu();
                            }
                        }
                    }
                }
            }
        }
    }
}
