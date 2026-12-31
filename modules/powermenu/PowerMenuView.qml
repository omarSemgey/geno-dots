import QtQuick
import QtQuick.Layouts
import "../.."

FocusScope {
    id: view

    property var colors: ServiceColors
    readonly property var cfg: Config
    readonly property var pm: cfg.powermenu

    property bool shown: false
    property var options: ServicePowerMenu.options
    readonly property int selected: ServicePopupController.selected("powermenu")

    signal accepted(int index)
    signal closeRequested

    // Start from the palette's tertiary hue: it already sits away from primary,
    // so it doesn't need a large rotation that often landed on green. Only when
    // tertiary is too close to the red shutdown color do we rotate it by the
    // configured offset, picking whichever side is further from error.
    readonly property color rebootAccent: {
        const th = colors.tertiary.hslHue;
        const eh = colors.error.hslHue;
        if (!Number.isFinite(th) || !Number.isFinite(eh))
            return colors.tertiary;
        const distance = h => {
            const d = Math.abs(h - eh) % 360;
            return Math.min(d, 360 - d);
        };
        const off = pm.rebootHueOffset;
        let h = th;
        if (distance(th) < off) {
            const c1 = (th + off + 360) % 360;
            const c2 = (th - off + 360) % 360;
            h = distance(c1) >= distance(c2) ? c1 : c2;
        }
        return Qt.hsla(h / 360, Math.min(0.8, Math.max(0.35, colors.tertiary.hslSaturation)), Math.min(0.75, Math.max(0.55, colors.tertiary.hslLightness)), 1);
    }
    readonly property var accents: [colors.primary, colors.error, rebootAccent]

    function a(c, x) {
        return Qt.rgba(c.r, c.g, c.b, x);
    }

    focus: true
    opacity: shown ? 1 : 0
    Behavior on opacity {
        NumberAnimation {
            duration: ComponentMaterial3Anim.presets.standard.duration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: ComponentMaterial3Anim.presets.standard.curve
        }
    }
    function move(d) {
        ServicePopupController.move("powermenu", d, options.length);
    }

    Keys.onPressed: event => {
        switch (event.key) {
        case Qt.Key_Left:
        case Qt.Key_Up:
            move(-1);
            break;
        case Qt.Key_Right:
        case Qt.Key_Down:
            move(1);
            break;
        case Qt.Key_Return:
        case Qt.Key_Enter:
            accepted(selected);
            break;
        case Qt.Key_Escape:
            closeRequested();
            break;
        default:
            return;
        }
        event.accepted = true;
    }

    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop {
                position: 0.0
                color: view.a(colors.shadow, Math.min(view.pm.overlayCapNear, view.pm.overlayOpacity + view.pm.overlayAddNear))
            }
            GradientStop {
                position: 1.0
                color: view.a(colors.shadow, Math.min(view.pm.overlayCapFar, view.pm.overlayOpacity + view.pm.overlayAddFar))
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        onClicked: view.closeRequested()
    }

    Rectangle {
        id: card
        anchors.centerIn: parent
        width: content.implicitWidth + 80
        height: content.implicitHeight + 72
        radius: Appearance.shape.hero + 4
        color: view.a(colors.surfaceContainer, view.pm.opacity)
        border.width: Appearance.border.standard
        border.color: view.a(colors.outlineVariant, Appearance.stateOpacity.onSurfaceStrong)
        scale: view.shown ? 1 : 0.85
        Behavior on scale {
            NumberAnimation {
                duration: ComponentMaterial3Anim.presets.emphasized.duration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: ComponentMaterial3Anim.presets.emphasized.curve
            }
        }

        Rectangle {
            anchors.fill: parent
            radius: card.radius
            antialiasing: true
            gradient: Gradient {
                // A finer, monotonic alpha curve. Few stops over a tall surface
                // produced visible banding, so intermediate stops ease the fade.
                GradientStop {
                    position: 0.00
                    color: view.a(view.accents[view.selected], Appearance.stateOpacity.selectedSoft)
                }
                GradientStop {
                    position: 0.15
                    color: view.a(view.accents[view.selected], Appearance.stateOpacity.selectedSoft * 0.70)
                }
                GradientStop {
                    position: 0.30
                    color: view.a(view.accents[view.selected], Appearance.stateOpacity.selectedSoft * 0.48)
                }
                GradientStop {
                    position: 0.45
                    color: view.a(view.accents[view.selected], Appearance.stateOpacity.selectedSoft * 0.32)
                }
                GradientStop {
                    position: 0.60
                    color: view.a(view.accents[view.selected], Appearance.stateOpacity.selectedSoft * 0.21)
                }
                GradientStop {
                    position: 0.75
                    color: view.a(view.accents[view.selected], Appearance.stateOpacity.selectedSoft * 0.12)
                }
                GradientStop {
                    position: 0.90
                    color: view.a(view.accents[view.selected], Appearance.stateOpacity.selectedSoft * 0.05)
                }
                GradientStop {
                    position: 1.00
                    color: view.a(view.accents[view.selected], 0.0)
                }
            }
        }

        Rectangle {
            x: card.radius * 0.8
            y: 1
            width: parent.width - card.radius * 1.6
            height: 1
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop {
                    position: 0.0
                    color: view.a(colors.surfaceContent, 0.0)
                }
                GradientStop {
                    position: 0.5
                    color: view.a(colors.surfaceContent, Appearance.stateOpacity.dragged)
                }
                GradientStop {
                    position: 1.0
                    color: view.a(colors.surfaceContent, 0.0)
                }
            }
        }

        MouseArea {
            anchors.fill: parent
        }

        ColumnLayout {
            id: content
            anchors.centerIn: parent
            spacing: Appearance.space.section + 4

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: "Power Menu"
                font.family: Appearance.fontFamily
                font.pixelSize: Appearance.typography.titleLarge.size
                font.weight: Font.DemiBold
                font.letterSpacing: 0.4
                color: colors.surfaceContent
            }

            Row {
                Layout.alignment: Qt.AlignHCenter
                spacing: view.pm.buttonSpacing + 2

                Repeater {
                    model: view.options

                    delegate: Item {
                        id: tile
                        required property var modelData
                        required property int index
                        readonly property bool current: index === view.selected
                        readonly property color accent: view.accents[index]

                        width: view.pm.buttonSize + 44
                        height: view.pm.buttonSize + 76
                        scale: current ? 1.06 : 1

                        Behavior on scale {
                            NumberAnimation {
                                duration: ComponentMaterial3Anim.presets.standard.duration
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: ComponentMaterial3Anim.presets.emphasized.curve
                            }
                        }

                        Rectangle {
                            anchors.fill: parent
                            anchors.margins: pm.optionMargin
                            radius: Appearance.shape.hero + 4
                            color: "transparent"
                            border.width: pm.focusRingWidth
                            border.color: view.a(tile.accent, tile.current ? 0.16 : 0)
                            Behavior on border.color {
                                ColorAnimation {
                                    duration: ComponentMaterial3Anim.presets.crossfade.duration
                                    easing.type: ComponentMaterial3Anim.presets.crossfade.easing
                                }
                            }
                        }

                        Rectangle {
                            anchors.fill: parent
                            radius: view.pm.buttonRadius + 6
                            color: tile.current ? "transparent" : view.a(colors.surfaceContainerHigh, Appearance.stateOpacity.soft)
                            border.width: tile.current ? 2 : 1
                            border.color: tile.current ? tile.accent : view.a(colors.outlineVariant, Appearance.stateOpacity.soft)
                            Behavior on border.color {
                                ColorAnimation {
                                    duration: ComponentMaterial3Anim.presets.crossfade.duration
                                    easing.type: ComponentMaterial3Anim.presets.crossfade.easing
                                }
                            }

                            gradient: Gradient {
                                GradientStop {
                                    position: 0.0
                                    color: tile.current ? view.a(tile.accent, Appearance.stateOpacity.accentBorder) : view.a(colors.surfaceContainerHigh, Appearance.stateOpacity.soft)
                                }
                                GradientStop {
                                    position: 1.0
                                    color: tile.current ? view.a(tile.accent, Appearance.stateOpacity.divider) : view.a(colors.surfaceContainerHigh, Appearance.stateOpacity.soft)
                                }
                            }
                        }

                        ColumnLayout {
                            anchors.centerIn: parent
                            spacing: Appearance.space.relaxed - 2

                            Rectangle {
                                Layout.alignment: Qt.AlignHCenter
                                width: view.pm.buttonSize - 40
                                height: view.pm.buttonSize - 40
                                radius: width / 2
                                color: tile.current ? tile.accent : view.a(colors.surfaceContainerHighest, Appearance.stateOpacity.onSurfaceStrong)
                                border.width: tile.current ? 0 : 1
                                border.color: view.a(tile.accent, Appearance.stateOpacity.occupied)
                                Behavior on color {
                                    ColorAnimation {
                                        duration: ComponentMaterial3Anim.presets.standard.duration
                                        easing.type: ComponentMaterial3Anim.presets.standard.easing
                                    }
                                }

                                Text {
                                    anchors.centerIn: parent
                                    text: tile.modelData.icon
                                    font.family: Appearance.materialIconFont
                                    font.pixelSize: view.pm.buttonIconSize
                                    color: tile.current ? colors.surface : tile.accent
                                }
                            }

                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: tile.modelData.label
                                font.family: Appearance.fontFamily
                                font.pixelSize: Appearance.typography.titleSmall.size + 3
                                font.weight: Font.Bold
                                color: tile.current ? tile.accent : colors.surfaceContent
                            }

                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: tile.modelData.hint
                                font.family: Appearance.fontFamily
                                font.pixelSize: view.pm.buttonLabelSize
                                color: colors.surfaceVariantContent
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onPositionChanged: ServicePopupController.setSelected("powermenu", tile.index)
                            onClicked: view.accepted(tile.index)
                        }
                    }
                }
            }
        }
    }
}
