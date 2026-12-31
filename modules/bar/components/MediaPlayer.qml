import QtQuick 6.10
import QtQuick.Layouts 6.10
import Quickshell
import "../../.."

Item {
    id: root

    readonly property var cfg: Config
    readonly property var mcfg: cfg.bar.mediaPlayer
    property var colors: ServiceColors

    property var barWindow
    property var mediaPopup

    implicitWidth: hasMedia ? contentRow.implicitWidth : mcfg.emptyWidth
    implicitHeight: mcfg.emptyHeight
    visible: true

    property string title: ServicePlayers.title
    property string status: ServicePlayers.status

    property bool hasMedia: ServicePlayers.hasMedia
    property bool isPlaying: ServicePlayers.isPlaying

    property real position: ServicePlayers.position
    property real length: ServicePlayers.length

    readonly property real progressPercent: ServicePlayers.progressPercent

    RowLayout {
        id: noMediaRow
        anchors.centerIn: parent
        spacing: mcfg.noMediaSpacing
        visible: !hasMedia
        opacity: !hasMedia ? 1 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: ComponentMaterial3Anim.presets.standard.duration
                easing.type: ComponentMaterial3Anim.presets.standard.easing
            }
        }

        Text {
            text: "󰎇"
            font.family: Appearance.materialIconFont
            font.pixelSize: cfg.bar.indicators.iconSize
            color: Qt.rgba(colors.surfaceContent.r, colors.surfaceContent.g, colors.surfaceContent.b, Appearance.stateOpacity.dim)
            Layout.alignment: Qt.AlignVCenter
        }

        Text {
            text: "No media"
            font.family: Appearance.fontFamily
            font.pixelSize: cfg.bar.indicators.valueSize
            font.weight: Font.Medium
            color: Qt.rgba(colors.surfaceContent.r, colors.surfaceContent.g, colors.surfaceContent.b, Appearance.stateOpacity.dim)
            Layout.alignment: Qt.AlignVCenter
        }
    }

    MouseArea {
        id: noMediaMouse
        anchors.fill: parent
        visible: !hasMedia
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
    }

    RowLayout {
        id: contentRow
        anchors.centerIn: parent
        spacing: Appearance.space.compact
        visible: hasMedia
        opacity: hasMedia ? 1 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: ComponentMaterial3Anim.presets.standard.duration
                easing.type: ComponentMaterial3Anim.presets.standard.easing
            }
        }

        Item {
            Layout.preferredWidth: mcfg.artSize
            Layout.preferredHeight: mcfg.artSize
            Layout.alignment: Qt.AlignVCenter

            Rectangle {
                visible: root.isPlaying
                anchors.centerIn: parent
                width: mcfg.artSize + 2
                height: mcfg.artSize + 2
                radius: (mcfg.artSize + 2) / 2
                color: "transparent"
                border.width: Appearance.border.standard
                border.color: Qt.rgba(colors.primary.r, colors.primary.g, colors.primary.b, Appearance.stateOpacity.accentBorder)
            }

            Rectangle {
                anchors.centerIn: parent
                width: mcfg.controlIconSize
                height: mcfg.controlIconSize
                radius: mcfg.controlIconRadius
                color: colors.surfaceContainerLow

                Repeater {
                    model: 2

                    Rectangle {
                        anchors.centerIn: parent
                        width: mcfg.visualizerMaxWidth - index * mcfg.visualizerStep
                        height: width
                        radius: width / 2
                        color: "transparent"
                        border.width: 0.5
                        border.color: Qt.rgba(root.colors.surfaceContent.r, root.colors.surfaceContent.g, root.colors.surfaceContent.b, Appearance.stateOpacity.hover)
                    }
                }

                Rectangle {
                    anchors.centerIn: parent
                    width: mcfg.dotSize
                    height: mcfg.dotSize
                    radius: mcfg.dotSize / 2
                    color: colors.primary

                    Rectangle {
                        anchors.centerIn: parent
                        width: mcfg.visualizerDotSize
                        height: mcfg.visualizerDotSize
                        radius: mcfg.visualizerDotRadius
                        color: Qt.rgba(root.colors.shadow.r, root.colors.shadow.g, root.colors.shadow.b, Appearance.stateOpacity.scrimStrong)
                    }
                }
            }
        }

        Item {
            Layout.preferredWidth: mcfg.controlAreaWidth
            Layout.preferredHeight: parent.height
            Layout.alignment: Qt.AlignVCenter
            clip: true

            Text {
                id: titleText
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                text: root.hasMedia ? (root.title.length > 0 ? root.title : "Unknown title") : "No media"
                color: colors.surfaceContent
                font.pixelSize: cfg.bar.indicators.valueSize
                font.weight: Font.Medium
                font.family: Appearance.fontFamily
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
            }
        }

        Rectangle {
            Layout.preferredWidth: 1
            Layout.preferredHeight: mcfg.separatorHeight
            Layout.alignment: Qt.AlignVCenter
            radius: 0.5
            color: Qt.rgba(colors.surfaceContent.r, colors.surfaceContent.g, colors.surfaceContent.b, Appearance.stateOpacity.selected)
        }

        RowLayout {
            Layout.alignment: Qt.AlignVCenter
            spacing: mcfg.controlButtonSpacing

            Rectangle {
                Layout.preferredWidth: mcfg.artSize
                Layout.preferredHeight: mcfg.artSize
                radius: mcfg.artSize / 2
                color: prevArea.containsMouse ? Qt.rgba(colors.surfaceContent.r, colors.surfaceContent.g, colors.surfaceContent.b, Appearance.stateOpacity.focus) : "transparent"
                scale: prevArea.pressed ? 0.9 : 1.0

                Behavior on color {
                    ColorAnimation {
                        duration: ComponentMaterial3Anim.presets.micro.duration
                        easing.type: ComponentMaterial3Anim.presets.micro.easing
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
                    text: "󰒮"
                    font.family: Appearance.materialIconFont
                    font.pixelSize: Appearance.typography.captionLarge.size
                    color: prevArea.containsMouse ? colors.primary : colors.surfaceContent

                    Behavior on color {
                        ColorAnimation {
                            duration: ComponentMaterial3Anim.presets.micro.duration
                            easing.type: ComponentMaterial3Anim.presets.micro.easing
                        }
                    }
                }

                MouseArea {
                    id: prevArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: ServicePlayers.previous()
                }
            }

            Rectangle {
                Layout.preferredWidth: mcfg.artSize + 4
                Layout.preferredHeight: mcfg.artSize + 4
                radius: (mcfg.artSize + 4) / 2
                color: playArea.containsMouse ? Qt.lighter(colors.primary, mcfg.playHoverLighten) : colors.primary
                scale: playArea.pressed ? 0.85 : (playArea.containsMouse ? 1.05 : 1.0)

                Behavior on scale {
                    NumberAnimation {
                        duration: ComponentMaterial3Anim.presets.micro.duration
                        easing.type: ComponentMaterial3Anim.presets.micro.easing
                    }
                }

                Rectangle {
                    anchors.centerIn: parent
                    width: parent.width + 4
                    height: parent.height + 4
                    radius: width / 2
                    color: "transparent"
                    border.width: mcfg.visualizerDotSize
                    border.color: Qt.rgba(colors.primary.r, colors.primary.g, colors.primary.b, playArea.containsMouse ? Appearance.stateOpacity.accentBorder : 0)
                    z: -1

                    Behavior on border.color {
                        ColorAnimation {
                            duration: ComponentMaterial3Anim.presets.quick.duration
                            easing.type: ComponentMaterial3Anim.presets.quick.easing
                        }
                    }
                }

                Text {
                    anchors.centerIn: parent
                    anchors.horizontalCenterOffset: root.isPlaying ? 0 : 1
                    text: root.isPlaying ? "󰏤" : "󰐊"
                    font.family: Appearance.materialIconFont
                    font.pixelSize: cfg.bar.indicators.iconSize
                    color: colors.primaryContent
                }

                MouseArea {
                    id: playArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: ServicePlayers.togglePlaying()
                }
            }

            Rectangle {
                Layout.preferredWidth: mcfg.artSize
                Layout.preferredHeight: mcfg.artSize
                radius: mcfg.artSize / 2
                color: nextArea.containsMouse ? Qt.rgba(colors.surfaceContent.r, colors.surfaceContent.g, colors.surfaceContent.b, Appearance.stateOpacity.focus) : "transparent"
                scale: nextArea.pressed ? 0.9 : 1.0

                Behavior on color {
                    ColorAnimation {
                        duration: ComponentMaterial3Anim.presets.micro.duration
                        easing.type: ComponentMaterial3Anim.presets.micro.easing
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
                    text: "󰒭"
                    font.family: Appearance.materialIconFont
                    font.pixelSize: Appearance.typography.captionLarge.size
                    color: nextArea.containsMouse ? colors.primary : colors.surfaceContent

                    Behavior on color {
                        ColorAnimation {
                            duration: ComponentMaterial3Anim.presets.micro.duration
                            easing.type: ComponentMaterial3Anim.presets.micro.easing
                        }
                    }
                }

                MouseArea {
                    id: nextArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: ServicePlayers.next()
                }
            }
        }

        Item {
            Layout.preferredWidth: mcfg.progressWidth
            Layout.preferredHeight: mcfg.progressHeight
            Layout.alignment: Qt.AlignVCenter

            Rectangle {
                anchors.fill: parent
                radius: mcfg.progressRadius
                clip: true
                color: Qt.rgba(colors.surfaceContent.r, colors.surfaceContent.g, colors.surfaceContent.b, Appearance.stateOpacity.tile)

                Rectangle {
                    anchors.left: parent.left
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    width: parent.width * root.progressPercent
                    radius: mcfg.progressRadius
                    color: colors.primary

                    Rectangle {
                        x: parent.width - 3
                        anchors.verticalCenter: parent.verticalCenter
                        width: mcfg.handleSize
                        height: mcfg.handleSize
                        radius: mcfg.handleRadius
                        color: colors.primaryContent
                    }
                }
            }
        }
    }
}
