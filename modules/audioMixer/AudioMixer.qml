import QtQuick 6.10
import QtQuick.Layouts 6.10
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

import "../.."

// Standalone popup: one card per playing application. Stream discovery, glyphs,
// level maths and volume throttling live in ServiceAudio; this view only
// renders the service model and forwards input. The window keeps the same fixed
// height as the other normal popups, so layer-shell never shifts it; the card
// follows its content up to that shared maximum and the input mask follows the card.
PanelWindow {
    id: root

    property var colors: ServiceColors
    screen: ServiceScreens.focusedScreen

    readonly property var cfg: Config
    readonly property var mcfg: cfg.audioMixer
    readonly property var pcfg: Appearance.ui.popup
    readonly property bool isOpen: ServiceShellState.isOpen("audiomixer")
    readonly property var streams: ServiceAudio.appRows
    readonly property int count: ServiceAudio.appCount

    readonly property int chrome: pcfg.contentMargin * 2 + mcfg.headerHeight + 1 + pcfg.contentSpacing * 2
    readonly property int windowHeight: Appearance.ui.window.keybindsHeight
    readonly property int cardHeight: Math.min(windowHeight, chrome + (count > 0 ? count * mcfg.rowHeight + (count - 1) * mcfg.rowGap : mcfg.emptyHeight))

    implicitWidth: Appearance.ui.window.omniboxWidth
    implicitHeight: windowHeight

    // No anchors, same as Keybinds: the compositor centers the window in the free area under
    // the bar, so every popup of this height has exactly the same top edge.

    color: "transparent"
    visible: root.isOpen

    mask: Region {
        item: mixerCard
    }

    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    function alpha(c, a) {
        return Qt.rgba(c.r, c.g, c.b, a);
    }

    function close() {
        ServiceShellState.close("audiomixer");
    }

    onVisibleChanged: if (visible)
        ServiceAudio.refreshApps()

    FocusScope {
        id: panel

        anchors.fill: parent
        focus: true

        Keys.onEscapePressed: function (event) {
            root.close();
            event.accepted = true;
        }

        ComponentPopupContainer {
            id: mixerCard

            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            height: root.cardHeight

            Behavior on height {
                NumberAnimation {
                    duration: ComponentMaterial3Anim.presets.standard.duration
                    easing.type: ComponentMaterial3Anim.presets.standard.easing
                }
            }

            // ---- header
            ComponentPopupHeader {
                icon: "󱕂"
                title: "Audio Mixer"
                subtitle: root.count === 0 ? "No apps playing" : root.count + " playing"
            }

            // Fading divider, same one the other popups use.
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: pcfg.contentSeparatorHeight

                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop {
                        position: 0.0
                        color: root.alpha(colors.surfaceContent, Appearance.stateOpacity.transparent)
                    }
                    GradientStop {
                        position: 0.5
                        color: root.alpha(colors.surfaceContent, Appearance.stateOpacity.hover)
                    }
                    GradientStop {
                        position: 1.0
                        color: root.alpha(colors.surfaceContent, Appearance.stateOpacity.transparent)
                    }
                }
            }

            // ---- one card per stream
            ListView {
                Layout.fillWidth: true
                Layout.fillHeight: true
                visible: root.count > 0
                clip: true
                spacing: mcfg.rowGap
                boundsBehavior: Flickable.StopAtBounds
                model: root.streams

                delegate: Rectangle {
                    id: card

                    required property int index
                    required property string sid
                    required property string label
                    required property string title
                    required property string kind
                    required property real volume
                    required property bool muted

                    readonly property color accent: [colors.primary, colors.secondary, colors.tertiary][index % 3]

                    // While dragging (and briefly after) the card shows the level being
                    // set, not the level the last pactl refresh reported.
                    property real dragLevel: 0
                    property bool dirty: false
                    readonly property bool engaged: sliderArea.pressed || settleTimer.running
                    readonly property real level: engaged ? dragLevel : volume
                    readonly property real frac: ServiceAudio.levelFraction(level)
                    readonly property bool boosted: ServiceAudio.isBoosted(level)
                    readonly property color levelColor: muted ? root.alpha(colors.surfaceVariantContent, Appearance.stateOpacity.muted) : boosted ? colors.error : accent

                    function flush() {
                        if (!dirty)
                            return;
                        dirty = false;
                        ServiceAudio.commitAppVolume(sid, dragLevel);
                    }

                    function update(px) {
                        dragLevel = ServiceAudio.levelFromPosition(px, slider.travel, slider.knob);
                        dirty = true;
                        ServiceAudio.setAppVolumeLive(sid, dragLevel);
                    }

                    function finish() {
                        flush();
                        settleTimer.restart();
                    }

                    function nudge(direction) {
                        dragLevel = ServiceAudio.stepAppVolume(sid, direction, level);
                        dirty = false;
                        settleTimer.restart();
                    }

                    function wheel(wheelEvent) {
                        // Match the OSD/bar handlers exactly: vertical wheel
                        // delta only, one step per gesture burst.
                        const delta = wheelEvent.angleDelta.y;
                        if (delta === 0)
                            return;
                        card.nudge(delta > 0 ? 1 : -1);
                        wheelEvent.accepted = true;
                    }

                    width: ListView.view.width
                    height: mcfg.rowHeight
                    radius: Appearance.shape.card
                    color: cardArea.hovered ? colors.surfaceContainerHighest : colors.surfaceContainerHigh
                    border.width: pcfg.borderWidth
                    border.color: cardArea.hovered ? root.alpha(card.accent, Appearance.stateOpacity.accentBorder) : root.alpha(colors.outlineVariant, Appearance.stateOpacity.medium)

                    Behavior on color {
                        ColorAnimation {
                            duration: ComponentMaterial3Anim.presets.quick.duration
                            easing.type: ComponentMaterial3Anim.presets.quick.easing
                        }
                    }
                    Behavior on border.color {
                        ColorAnimation {
                            duration: ComponentMaterial3Anim.presets.standard.duration
                            easing.type: ComponentMaterial3Anim.presets.standard.easing
                        }
                    }

                    // Same MouseArea.onWheel path used by the volume/brightness
                    // OSDs and bar icons, so touchpad scrolling works here too.
                    MouseArea {
                        id: cardArea

                        anchors.fill: parent
                        hoverEnabled: true

                        onWheel: wheel => card.wheel(wheel)
                    }

                    Timer {
                        id: settleTimer
                        interval: mcfg.settleDelayMs
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: Appearance.space.relaxed
                        spacing: Appearance.space.relaxed

                        Rectangle {
                            Layout.preferredWidth: mcfg.iconBoxSize
                            Layout.preferredHeight: mcfg.iconBoxSize
                            Layout.alignment: Qt.AlignVCenter
                            radius: Appearance.shape.card
                            color: root.alpha(card.accent, card.muted ? Appearance.stateOpacity.disabledContainer : Appearance.stateOpacity.selected)

                            Behavior on color {
                                ColorAnimation {
                                    duration: ComponentMaterial3Anim.presets.quick.duration
                                    easing.type: ComponentMaterial3Anim.presets.quick.easing
                                }
                            }

                            Text {
                                anchors.centerIn: parent
                                text: ServiceAudio.appGlyph(card.kind)
                                font.family: Appearance.materialIconFont
                                font.pixelSize: mcfg.iconSize
                                color: card.muted ? root.alpha(colors.surfaceVariantContent, Appearance.stateOpacity.muted) : card.accent
                            }

                            // Invisible transport target. No cursor, hover or
                            // layout change; wheel still behaves as it did on
                            // the rest of the card.
                            MouseArea {
                                anchors.fill: parent
                                onClicked: ServiceAudio.toggleAppPlayback(card.sid)
                                onWheel: wheel => card.wheel(wheel)
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignVCenter
                            spacing: Appearance.space.tiny

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: Appearance.space.compact

                                Text {
                                    Layout.fillWidth: true
                                    text: card.label
                                    font.family: Appearance.fontFamily
                                    font.pixelSize: mcfg.nameSize
                                    font.weight: Font.DemiBold
                                    color: colors.surfaceContent
                                    elide: Text.ElideRight
                                }

                                Text {
                                    text: card.muted && !card.engaged ? "Muted" : Math.round(card.level) + "%"
                                    font.family: Appearance.fontFamily
                                    font.pixelSize: mcfg.subSize
                                    font.weight: Font.DemiBold
                                    color: card.muted || card.boosted ? colors.error : card.accent
                                }
                            }

                            Text {
                                Layout.fillWidth: true
                                visible: text.length > 0
                                text: card.title
                                font.family: Appearance.fontFamily
                                font.pixelSize: mcfg.subSize
                                color: root.alpha(colors.surfaceVariantContent, Appearance.stateOpacity.subtle)
                                elide: Text.ElideRight
                            }

                            // Press or drag anywhere on the track.
                            Item {
                                id: slider

                                readonly property real knob: mcfg.sliderKnobSize
                                readonly property real travel: Math.max(1, width - knob)

                                Layout.fillWidth: true
                                Layout.preferredHeight: Appearance.space.section
                                Layout.topMargin: Appearance.space.tiny

                                Rectangle {
                                    id: track

                                    anchors.verticalCenter: parent.verticalCenter
                                    width: parent.width
                                    height: mcfg.sliderHeight
                                    radius: height / 2
                                    color: root.alpha(colors.surfaceVariantContent, Appearance.stateOpacity.selectedSoft)

                                    Rectangle {
                                        width: slider.knob / 2 + slider.travel * card.frac
                                        height: parent.height
                                        radius: parent.radius
                                        color: card.levelColor

                                        Behavior on width {
                                            enabled: !card.engaged
                                            NumberAnimation {
                                                duration: ComponentMaterial3Anim.presets.standard.duration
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

                                    // Unity mark: everything past it is boost.
                                    Rectangle {
                                        x: slider.knob / 2 + slider.travel * (ServiceAudio.unityVolume / ServiceAudio.volumeMax) - pcfg.borderWidth
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: pcfg.borderWidth * 2
                                        height: track.height + Appearance.space.compact
                                        radius: pcfg.borderWidth
                                        color: root.alpha(colors.surfaceContent, Appearance.stateOpacity.medium)
                                    }
                                }

                                // Handle: a dot with a ring in the card colour, so it reads
                                // as cut out of the fill.
                                Rectangle {
                                    id: handle

                                    anchors.verticalCenter: parent.verticalCenter
                                    x: slider.travel * card.frac
                                    width: slider.knob
                                    height: slider.knob
                                    radius: width / 2
                                    color: card.levelColor
                                    border.width: pcfg.searchFocusRingWidth
                                    border.color: card.color
                                    scale: sliderArea.pressed ? ComponentMaterial3Anim.scale.bouncePeak : sliderArea.containsMouse ? ComponentMaterial3Anim.scale.hover : 1

                                    Behavior on x {
                                        enabled: !card.engaged
                                        NumberAnimation {
                                            duration: ComponentMaterial3Anim.presets.standard.duration
                                            easing.type: ComponentMaterial3Anim.presets.standard.easing
                                        }
                                    }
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
                                }

                                MouseArea {
                                    id: sliderArea

                                    anchors.fill: parent
                                    anchors.topMargin: -Appearance.space.tiny
                                    anchors.bottomMargin: -Appearance.space.tiny
                                    hoverEnabled: true
                                    preventStealing: true
                                    cursorShape: pressed ? Qt.ClosedHandCursor : Qt.PointingHandCursor

                                    onPressed: mouse => card.update(mouse.x)
                                    onPositionChanged: mouse => {
                                        if (pressed)
                                            card.update(mouse.x);
                                    }
                                    onReleased: card.finish()
                                    onCanceled: card.finish()
                                    onWheel: wheel => card.wheel(wheel)
                                }
                            }
                        }

                        Rectangle {
                            Layout.preferredWidth: mcfg.muteButtonSize
                            Layout.preferredHeight: mcfg.muteButtonSize
                            Layout.alignment: Qt.AlignVCenter
                            radius: width / 2
                            scale: muteArea.pressed ? ComponentMaterial3Anim.scale.pressed : 1
                            color: card.muted ? root.alpha(colors.error, Appearance.stateOpacity.selected) : muteArea.containsMouse ? root.alpha(colors.surfaceContent, Appearance.stateOpacity.focus) : root.alpha(colors.surfaceContent, Appearance.stateOpacity.whisper)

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
                                text: ServiceAudio.volumeGlyph(card.level, card.muted)
                                font.family: Appearance.materialIconFont
                                font.pixelSize: mcfg.muteIconSize
                                color: card.muted ? colors.error : colors.surfaceVariantContent
                            }

                            MouseArea {
                                id: muteArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: ServiceAudio.toggleAppMute(card.sid)
                                onWheel: wheel => card.wheel(wheel)
                            }
                        }
                    }
                }
            }

            // ---- nothing playing
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                visible: root.count === 0

                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: Appearance.space.compact

                    Rectangle {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.preferredWidth: mcfg.emptyIconBoxSize
                        Layout.preferredHeight: mcfg.emptyIconBoxSize
                        radius: width / 2
                        color: root.alpha(colors.primary, Appearance.stateOpacity.tile)
                        border.width: pcfg.borderWidth
                        border.color: root.alpha(colors.primary, Appearance.stateOpacity.border)

                        Text {
                            anchors.centerIn: parent
                            text: "󰝟"
                            font.family: Appearance.materialIconFont
                            font.pixelSize: mcfg.emptyIconSize
                            color: root.alpha(colors.primary, Appearance.stateOpacity.focusRing)
                        }
                    }

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.topMargin: Appearance.space.tiny
                        text: "Nothing is playing"
                        font.family: Appearance.fontFamily
                        font.pixelSize: mcfg.emptyMessageSize
                        font.weight: Font.Medium
                        color: colors.surfaceContent
                    }

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: "Apps that make sound will show up here"
                        font.family: Appearance.fontFamily
                        font.pixelSize: mcfg.subSize
                        color: root.alpha(colors.surfaceVariantContent, Appearance.stateOpacity.subtle)
                    }
                }
            }
        }
    }

    IpcHandler {
        target: "audiomixer"

        function toggle() {
            if (root.isOpen)
                root.close();
            else
                ServiceShellState.show("audiomixer");
        }
    }
}
