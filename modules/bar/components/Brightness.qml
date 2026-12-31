import QtQuick 6.10
import QtQuick.Layouts 6.10
import Quickshell
import "../../.."

Item {
    id: root

    property var barWindow
    property string screenName: ""

    readonly property var cfg: Config
    property var colors: ServiceColors
    readonly property var brightness: ServiceBrightness
    readonly property bool isHovered: mouseArea.containsMouse
    readonly property string targetScreenName: root.screenName || ServiceScreens.cursorScreenName || (ServiceScreens.focusedScreen?.name ?? "")
    readonly property bool available: brightness.availableForScreen(root.targetScreenName)
    readonly property int percentage: brightness.percentageForScreen(root.targetScreenName)

    implicitWidth: brightnessRow.implicitWidth
    implicitHeight: cfg.bar.indicators.iconHeight

    RowLayout {
        id: brightnessRow
        anchors.centerIn: parent
        spacing: cfg.bar.indicators.tightSpacing

        Text {
            id: brightnessIcon

            text: {
                if (percentage >= 75)
                    return "󰃠";
                if (percentage >= 50)
                    return "󰃟";
                if (percentage >= 25)
                    return "󰃞";
                return "󰃝";
            }

            font.family: Appearance.materialIconFont
            font.pixelSize: cfg.bar.indicators.iconSize

            color: {
                if (!root.available)
                    return Qt.rgba(colors.surfaceContent.r, colors.surfaceContent.g, colors.surfaceContent.b, Appearance.stateOpacity.muted);
                if (isHovered)
                    return colors.primary;
                return colors.surfaceContent;
            }

            Behavior on color {
                ColorAnimation {
                    duration: ComponentMaterial3Anim.presets.quick.duration
                    easing.type: ComponentMaterial3Anim.presets.quick.easing
                }
            }

            scale: isHovered ? 1.05 : 1.0
            Behavior on scale {
                NumberAnimation {
                    duration: ComponentMaterial3Anim.presets.micro.duration
                    easing.type: ComponentMaterial3Anim.presets.micro.easing
                }
            }
        }

        Text {
            id: brightnessText

            text: root.available ? percentage : "—"
            font.family: Appearance.fontFamily
            font.pixelSize: cfg.bar.indicators.valueSize
            font.weight: Font.Medium

            color: Qt.rgba(colors.surfaceContent.r, colors.surfaceContent.g, colors.surfaceContent.b, root.available ? Appearance.stateOpacity.subtle : Appearance.stateOpacity.muted)

            Behavior on color {
                ColorAnimation {
                    duration: ComponentMaterial3Anim.presets.quick.duration
                    easing.type: ComponentMaterial3Anim.presets.quick.easing
                }
            }

            Behavior on text {
                SequentialAnimation {
                    NumberAnimation {
                        target: brightnessText
                        property: "scale"
                        to: 1.15
                        duration: ComponentMaterial3Anim.presets.micro.duration
                        easing.type: ComponentMaterial3Anim.presets.micro.easing
                    }
                    NumberAnimation {
                        target: brightnessText
                        property: "scale"
                        to: 1.0
                        duration: ComponentMaterial3Anim.presets.micro.duration
                        easing.type: ComponentMaterial3Anim.presets.micro.easing
                    }
                }
            }
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        anchors.margins: -Appearance.space.tiny
        hoverEnabled: true
        cursorShape: root.available ? Qt.PointingHandCursor : Qt.ArrowCursor

        onWheel: wheel => {
            if (!root.available)
                return;
            if (wheel.angleDelta.y > 0)
                brightness.increaseForScreen(root.targetScreenName);
            else
                brightness.decreaseForScreen(root.targetScreenName);
        }

        onClicked: {
            if (root.available)
                brightness.toggleLowestForScreen(root.targetScreenName);
        }
    }

    Connections {
        target: brightness
        function onBrightnessChanged() {
            pulseAnim.restart();
        }
    }

    SequentialAnimation {
        id: pulseAnim

        NumberAnimation {
            target: brightnessIcon
            property: "scale"
            to: 1.2
            duration: ComponentMaterial3Anim.presets.micro.duration
            easing.type: ComponentMaterial3Anim.presets.micro.easing
        }
        NumberAnimation {
            target: brightnessIcon
            property: "scale"
            to: isHovered ? 1.05 : 1.0
            duration: ComponentMaterial3Anim.presets.quick.duration
            easing.type: ComponentMaterial3Anim.presets.quick.easing
        }
    }
}
