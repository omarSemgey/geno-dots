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
    readonly property bool isMuted: audio.sourceMuted

    implicitWidth: micIcon.implicitWidth
    implicitHeight: cfg.bar.indicators.iconHeight

    RowLayout {
        anchors.centerIn: parent
        spacing: 0

        Text {
            id: micIcon

            text: isMuted ? "󰍭" : "󰍬"

            font.family: cfg.appearance.materialIconFont
            font.pixelSize: cfg.bar.indicators.micIconSize

            color: {
                if (isMuted)
                    return Qt.rgba(colors.surfaceContent.r, colors.surfaceContent.g, colors.surfaceContent.b, cfg.stateOpacity.muted);

                if (isHovered)
                    return colors.primary;

                return colors.surfaceContent;
            }

            Behavior on color {
                ColorAnimation {
                    duration: ComponentMaterial3Anim.duration.fast
                }
            }

            scale: isHovered ? 1.05 : 1.0

            Behavior on scale {
                NumberAnimation {
                    duration: ComponentMaterial3Anim.duration.quick
                }
            }
        }
    }

    MouseArea {
        id: mouseArea

        anchors.fill: parent
        anchors.margins: -cfg.spacing.tiny

        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor

        onClicked: audio.toggleSourceMute()
    }

    Connections {
        target: audio

        function onSourceMutedChanged() {
            pulseAnim.restart();
        }
    }

    SequentialAnimation {
        id: pulseAnim

        NumberAnimation {
            target: micIcon
            property: "scale"
            to: 1.2
            duration: ComponentMaterial3Anim.duration.ultraFast
        }

        NumberAnimation {
            target: micIcon
            property: "scale"
            to: isHovered ? 1.05 : 1.0
            duration: ComponentMaterial3Anim.duration.fast
        }
    }
}
