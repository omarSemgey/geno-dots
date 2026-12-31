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
    implicitHeight: expanded ? Appearance.ui.controlCenter.menuExpandedHeight : Appearance.ui.controlCenter.menuSelectorHeight

    Behavior on implicitHeight {
        NumberAnimation {
            duration: ComponentMaterial3Anim.presets.emphasized.duration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: ComponentMaterial3Anim.presets.emphasized.curve
        }
    }

    Rectangle {
        id: bg
        anchors.fill: parent
        radius: Appearance.ui.controlCenter.cardRadius + Appearance.ui.controlCenter.cardRadiusOffset
        color: root.active ? Qt.rgba(root.activeColor.r, root.activeColor.g, root.activeColor.b, Appearance.stateOpacity.accentContainer) : Qt.rgba(root.textColor.r, root.textColor.g, root.textColor.b, Appearance.stateOpacity.indicator)

        Behavior on color {
            ColorAnimation {
                duration: ComponentMaterial3Anim.presets.emphasized.duration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: ComponentMaterial3Anim.presets.standard.curve
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: bg.radius
        color: root.textColor
        opacity: mouseArea.pressed ? Appearance.stateOpacity.pressed : mouseArea.containsMouse ? Appearance.stateOpacity.hover : 0

        Behavior on opacity {
            NumberAnimation {
                duration: ComponentMaterial3Anim.presets.quick.duration
                easing.type: ComponentMaterial3Anim.presets.quick.easing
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
        anchors.leftMargin: Appearance.ui.controlCenter.menuMarginH
        anchors.rightMargin: Appearance.ui.controlCenter.menuMarginH
        anchors.topMargin: root.expanded ? Appearance.ui.controlCenter.menuMarginV : 0
        anchors.bottomMargin: root.expanded ? Appearance.ui.controlCenter.menuMarginV : 0
        spacing: root.expanded ? Appearance.ui.controlCenter.menuSpacing : 0

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.alignment: Qt.AlignVCenter
            spacing: Appearance.ui.controlCenter.menuSelectorSpacing

            Rectangle {
                Layout.preferredWidth: Appearance.ui.controlCenter.menuSelectorSize
                Layout.preferredHeight: Appearance.ui.controlCenter.menuSelectorSize
                radius: root.active ? Appearance.ui.controlCenter.menuSelectorActiveRadius : Appearance.ui.controlCenter.menuSelectorSize / 2
                color: root.active ? root.activeColor : Qt.rgba(root.textColor.r, root.textColor.g, root.textColor.b, Appearance.stateOpacity.hover)

                Behavior on radius {
                    NumberAnimation {
                        duration: ComponentMaterial3Anim.presets.emphasized.duration
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: ComponentMaterial3Anim.presets.standard.curve
                    }
                }
                Behavior on color {
                    ColorAnimation {
                        duration: ComponentMaterial3Anim.presets.emphasized.duration
                        easing.type: ComponentMaterial3Anim.presets.emphasized.easing
                    }
                }

                Text {
                    anchors.centerIn: parent
                    text: root.icon
                    font.family: Appearance.materialIconFont
                    font.pixelSize: Appearance.ui.controlCenter.menuSelectorIconSize
                    color: root.active ? Qt.rgba(root.colors.primaryContent.r, root.colors.primaryContent.g, root.colors.primaryContent.b, Appearance.stateOpacity.onSurfaceStrong) : root.textColor
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                spacing: Appearance.ui.controlCenter.menuSelectorTextSpacing

                Text {
                    Layout.fillWidth: true
                    text: root.label
                    font.family: Appearance.fontFamily
                    font.pixelSize: Appearance.ui.controlCenter.menuSelectorTitleSize
                    font.weight: Font.DemiBold
                    color: root.textColor
                    elide: Text.ElideRight
                    maximumLineCount: 1
                }

                Text {
                    Layout.fillWidth: true
                    text: root.subLabel
                    font.family: Appearance.fontFamily
                    font.pixelSize: Appearance.ui.controlCenter.menuSelectorSubtitleSize
                    color: root.active ? Qt.rgba(root.textColor.r, root.textColor.g, root.textColor.b, Appearance.stateOpacity.onSurfaceStrong) : Qt.rgba(root.textColor.r, root.textColor.g, root.textColor.b, Appearance.stateOpacity.medium)
                    elide: Text.ElideRight
                    maximumLineCount: 1
                }
            }

            Rectangle {
                Layout.preferredWidth: Appearance.ui.controlCenter.menuOptionIconSize
                Layout.preferredHeight: Layout.preferredWidth
                radius: Appearance.shape.control
                color: mixerArea.containsMouse ? Qt.rgba(root.textColor.r, root.textColor.g, root.textColor.b, Appearance.stateOpacity.hover) : "transparent"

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
                font.family: Appearance.materialIconFont
                font.pixelSize: Appearance.ui.controlCenter.menuOptionIconSize
                color: root.textColor
            }
        }

        Item {
            Layout.fillWidth: true
            implicitHeight: root.expanded ? optionsColumn.implicitHeight : 0
            clip: true

            Behavior on implicitHeight {
                NumberAnimation {
                    duration: ComponentMaterial3Anim.presets.emphasized.duration
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: ComponentMaterial3Anim.presets.emphasized.curve
                }
            }

            Column {
                id: optionsColumn
                width: parent.width
                spacing: Appearance.space.compact

                Repeater {
                    model: root.sinks

                    delegate: Rectangle {
                        required property var modelData

                        width: optionsColumn.width
                        height: Appearance.ui.controlCenter.menuOptionHeight
                        radius: Appearance.shape.panel
                        color: root.isCurrent(modelData) ? Qt.rgba(root.activeColor.r, root.activeColor.g, root.activeColor.b, Appearance.stateOpacity.selected) : "transparent"

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Appearance.ui.controlCenter.menuRowMarginH
                            anchors.rightMargin: Appearance.ui.controlCenter.menuRowMarginH
                            spacing: Appearance.ui.controlCenter.menuOptionSpacing

                            Text {
                                text: root.isCurrent(modelData) ? "󰄬" : "󰄰"
                                font.family: Appearance.materialIconFont
                                font.pixelSize: Appearance.ui.controlCenter.menuOptionIconSize
                                color: root.activeColor
                            }

                            Text {
                                Layout.fillWidth: true
                                text: modelData.description
                                font.family: Appearance.fontFamily
                                font.pixelSize: Appearance.ui.controlCenter.menuOptionTextSize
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
