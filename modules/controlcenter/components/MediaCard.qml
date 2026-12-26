import QtQuick 6.10
import QtQuick.Layouts 6.10
import Quickshell
import Quickshell.Widgets
import "../../.."

Item {
    id: root

    readonly property var cfg: Config
    readonly property var players: ServicePlayers
    property var colors: ServiceColors
    readonly property var cc: ServiceControlCenter
    readonly property var lyrics: ServiceLyrics

    readonly property var lines: lyrics.lines
    readonly property bool hasLyrics: lyrics.hasLyrics
    readonly property int lineIndex: Math.max(0, lyrics.lineIndex)

    Layout.fillWidth: true
    Layout.preferredHeight: hasLyrics ? 204 : 76
    visible: true

    Behavior on Layout.preferredHeight {
        NumberAnimation {
            duration: ComponentMaterial3Anim.duration.smooth
            easing.type: Easing.BezierSpline
            easing.bezierCurve: ComponentMaterial3Anim.curve.standard
        }
    }

    function follow() {
        lyricsView.currentIndex = Math.max(0, lineIndex);
    }
    onLineIndexChanged: follow()

    function ensureFollowing() {
        if (!cc.visible)
            return;
        follow();
        const item = lyricsView.currentItem;
        const off = item ? Math.abs((item.y - lyricsView.contentY) - lyricsView.preferredHighlightBegin) > 4 : false;
        if (off)
            lyricsView.positionViewAtIndex(Math.max(0, lineIndex), ListView.Center);
    }

    onLinesChanged: Qt.callLater(follow)
    Component.onCompleted: follow()

    Connections {
        target: root.lyrics
        function onChecked() {
            root.ensureFollowing();
        }
    }

    Connections {
        target: root.cc
        function onVisibleChanged() {
            if (!root.cc.visible)
                return;
            Qt.callLater(() => {
                root.follow();
                lyricsView.positionViewAtIndex(Math.max(0, root.lineIndex), ListView.Center);
            });
        }
    }

    Rectangle {
        id: bg
        anchors.fill: parent
        radius: cfg.ui.controlCenter.cardRadius + cfg.ui.controlCenter.mediaCardRadiusOffset
        color: colors.surfaceContainerHigh
        clip: true

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: cfg.ui.controlCenter.mediaCardMargin
            spacing: cfg.spacing.small

            RowLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: cfg.ui.controlCenter.mediaArtSize
                spacing: cfg.ui.controlCenter.mediaControlSpacing

                Item {
                    Layout.preferredWidth: cfg.ui.controlCenter.mediaArtSize
                    Layout.preferredHeight: cfg.ui.controlCenter.mediaArtSize

                    Rectangle {
                        anchors.fill: parent
                        radius: width / 2
                        color: Qt.rgba(colors.surfaceContent.r, colors.surfaceContent.g, colors.surfaceContent.b, cfg.stateOpacity.indicator)

                        Text {
                            anchors.centerIn: parent
                            visible: albumArt.status !== Image.Ready
                            text: "󰝚"
                            font.family: cfg.appearance.materialIconFont
                            font.pixelSize: cfg.ui.controlCenter.mediaArtTitleSize
                            color: Qt.rgba(colors.surfaceContent.r, colors.surfaceContent.g, colors.surfaceContent.b, cfg.stateOpacity.accentBorder)
                        }
                    }

                    ClippingWrapperRectangle {
                        anchors.fill: parent
                        radius: width / 2
                        color: "transparent"

                        Image {
                            id: albumArt
                            anchors.fill: parent
                            source: players.artUrl
                            fillMode: Image.PreserveAspectCrop
                            sourceSize: Qt.size(Math.max(1, Math.ceil(width * 2)), Math.max(1, Math.ceil(height * 2)))
                            asynchronous: true
                            smooth: true
                            opacity: status === Image.Ready ? 1 : 0

                            Behavior on opacity {
                                NumberAnimation {
                                    duration: ComponentMaterial3Anim.duration.standard
                                }
                            }
                        }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: cfg.ui.controlCenter.statsSpacing

                    Text {
                        Layout.fillWidth: true
                        text: players.hasMedia ? players.title : "No Media"
                        font.family: cfg.fontFamily
                        font.pixelSize: cfg.ui.controlCenter.mediaSubSize
                        font.weight: Font.Bold
                        color: colors.surfaceContent
                        elide: Text.ElideRight
                    }

                    Text {
                        Layout.fillWidth: true
                        text: players.artist
                        visible: text !== ""
                        font.family: cfg.fontFamily
                        font.pixelSize: cfg.typography.bodySmall.size - 1
                        color: colors.surfaceVariantContent
                        elide: Text.ElideRight
                    }
                }

                Rectangle {
                    Layout.preferredWidth: cfg.ui.controlCenter.mediaButtonSmall
                    Layout.preferredHeight: cfg.ui.controlCenter.mediaButtonSmall
                    radius: cfg.ui.controlCenter.mediaButtonSmallRadius
                    color: prevMouse.containsMouse ? Qt.rgba(colors.surfaceContent.r, colors.surfaceContent.g, colors.surfaceContent.b, cfg.stateOpacity.pressed) : "transparent"

                    Text {
                        anchors.centerIn: parent
                        text: "󰒮"
                        font.family: cfg.appearance.materialIconFont
                        font.pixelSize: cfg.typography.cardTitle.size
                        color: colors.surfaceContent
                    }

                    MouseArea {
                        id: prevMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: players.previous()
                    }
                }

                Rectangle {
                    Layout.preferredWidth: cfg.ui.controlCenter.mediaButtonLarge
                    Layout.preferredHeight: cfg.ui.controlCenter.mediaButtonLarge
                    radius: cfg.ui.controlCenter.mediaButtonLargeRadius
                    color: colors.primary
                    scale: playMouse.pressed ? 0.9 : 1

                    Behavior on scale {
                        NumberAnimation {
                            duration: ComponentMaterial3Anim.duration.quick
                        }
                    }

                    Text {
                        anchors.centerIn: parent
                        text: players.isPlaying ? "󰏤" : "󰐊"
                        font.family: cfg.appearance.materialIconFont
                        font.pixelSize: cfg.typography.display.size
                        color: colors.primaryContent
                    }

                    MouseArea {
                        id: playMouse
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: players.togglePlaying()
                    }
                }

                Rectangle {
                    Layout.preferredWidth: cfg.ui.controlCenter.mediaButtonSmall
                    Layout.preferredHeight: cfg.ui.controlCenter.mediaButtonSmall
                    radius: cfg.ui.controlCenter.mediaButtonSmallRadius
                    color: nextMouse.containsMouse ? Qt.rgba(colors.surfaceContent.r, colors.surfaceContent.g, colors.surfaceContent.b, cfg.stateOpacity.pressed) : "transparent"

                    Text {
                        anchors.centerIn: parent
                        text: "󰒭"
                        font.family: cfg.appearance.materialIconFont
                        font.pixelSize: cfg.typography.cardTitle.size
                        color: colors.surfaceContent
                    }

                    MouseArea {
                        id: nextMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: players.next()
                    }
                }
            }

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                opacity: root.hasLyrics ? 1 : 0

                Behavior on opacity {
                    NumberAnimation {
                        duration: ComponentMaterial3Anim.duration.slow
                    }
                }

                ListView {
                    id: lyricsView
                    anchors.fill: parent
                    model: root.lines
                    interactive: false
                    currentIndex: 0
                    highlightRangeMode: ListView.StrictlyEnforceRange
                    preferredHighlightBegin: height / 2 - 20
                    preferredHighlightEnd: height / 2 + 20
                    highlightMoveDuration: ComponentMaterial3Anim.duration.slow + 100

                    delegate: Text {
                        required property var modelData
                        required property int index
                        readonly property bool current: index === root.lineIndex

                        width: lyricsView.width
                        height: cfg.ui.controlCenter.mediaListItemHeight
                        text: modelData.text || "♪"
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        wrapMode: Text.WordWrap
                        maximumLineCount: 2
                        elide: Text.ElideRight
                        font.family: cfg.fontFamily
                        font.pixelSize: cfg.ui.controlCenter.mediaSubSize
                        font.weight: current ? Font.Bold : Font.Medium
                        color: current ? root.colors.primary : root.colors.surfaceVariantContent
                        opacity: current ? 1 : 0.45

                        Behavior on opacity {
                            NumberAnimation {
                                duration: ComponentMaterial3Anim.duration.slow
                            }
                        }
                        Behavior on color {
                            ColorAnimation {
                                duration: ComponentMaterial3Anim.duration.slow
                            }
                        }
                    }
                }

                Rectangle {
                    anchors {
                        top: parent.top
                        left: parent.left
                        right: parent.right
                    }
                    height: cfg.ui.controlCenter.mediaRowHeight
                    gradient: Gradient {
                        GradientStop {
                            position: 0
                            color: colors.surfaceContainerHigh
                        }
                        GradientStop {
                            position: 1
                            color: Qt.rgba(colors.surfaceContainerHigh.r, colors.surfaceContainerHigh.g, colors.surfaceContainerHigh.b, 0)
                        }
                    }
                }

                Rectangle {
                    anchors {
                        bottom: parent.bottom
                        left: parent.left
                        right: parent.right
                    }
                    height: cfg.ui.controlCenter.mediaRowHeight
                    gradient: Gradient {
                        GradientStop {
                            position: 0
                            color: Qt.rgba(colors.surfaceContainerHigh.r, colors.surfaceContainerHigh.g, colors.surfaceContainerHigh.b, 0)
                        }
                        GradientStop {
                            position: 1
                            color: colors.surfaceContainerHigh
                        }
                    }
                }
            }
        }
    }
}
