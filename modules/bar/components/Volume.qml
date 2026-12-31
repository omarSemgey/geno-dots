import QtQuick 6.10
import QtQuick.Layouts 6.10
import Quickshell
import "../../.."

Item {
    id: root

    property var barWindow

    readonly property var cfg: Config
    property var colors: ServiceColors
    readonly property var audio: ServiceAudio
    readonly property bool isHovered: mouseArea.containsMouse
    readonly property bool isMuted: audio.muted
    readonly property int percentage: audio.percentage

    implicitWidth: volumeRow.implicitWidth
    implicitHeight: cfg.bar.indicators.iconHeight

    RowLayout {
        id: volumeRow
        anchors.centerIn: parent
        spacing: cfg.bar.indicators.tightSpacing

        Text {
            id: volumeIcon

            text: {
                if (isMuted)
                    return "󰖁";
                if (percentage >= 70)
                    return "󰕾";
                if (percentage >= 30)
                    return "󰖀";
                return "󰕿";
            }

            font.family: Appearance.materialIconFont
            font.pixelSize: cfg.bar.indicators.audioIconSize

            color: {
                if (isMuted)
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
            id: volumeText

            text: percentage
            font.family: Appearance.fontFamily
            font.pixelSize: cfg.bar.indicators.valueSize
            font.weight: Font.Medium

            color: {
                if (isMuted)
                    return Qt.rgba(colors.surfaceContent.r, colors.surfaceContent.g, colors.surfaceContent.b, Appearance.stateOpacity.muted);
                return Qt.rgba(colors.surfaceContent.r, colors.surfaceContent.g, colors.surfaceContent.b, Appearance.stateOpacity.subtle);
            }

            Behavior on color {
                ColorAnimation {
                    duration: ComponentMaterial3Anim.presets.quick.duration
                    easing.type: ComponentMaterial3Anim.presets.quick.easing
                }
            }

            Behavior on text {
                SequentialAnimation {
                    NumberAnimation {
                        target: volumeText
                        property: "scale"
                        to: 1.15
                        duration: ComponentMaterial3Anim.presets.micro.duration
                        easing.type: ComponentMaterial3Anim.presets.micro.easing
                    }
                    NumberAnimation {
                        target: volumeText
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
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton

        onWheel: wheel => {
            if (wheel.angleDelta.y > 0) {
                audio.increaseVolume();
            } else {
                audio.decreaseVolume();
            }
        }

        onClicked: mouse => {
            if (mouse.button === Qt.RightButton)
                ServiceShellState.toggle("audiomixer");
            else
                audio.toggleMute();
        }
    }

    Connections {
        target: audio
        function onPercentageChanged() {
            pulseAnim.restart();
        }
    }

    SequentialAnimation {
        id: pulseAnim

        NumberAnimation {
            target: volumeIcon
            property: "scale"
            to: 1.2
            duration: ComponentMaterial3Anim.presets.micro.duration
            easing.type: ComponentMaterial3Anim.presets.micro.easing
        }
        NumberAnimation {
            target: volumeIcon
            property: "scale"
            to: isHovered ? 1.05 : 1.0
            duration: ComponentMaterial3Anim.presets.quick.duration
            easing.type: ComponentMaterial3Anim.presets.quick.easing
        }
    }
}
