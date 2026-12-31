import QtQuick 6.10
import QtQuick.Layouts 6.10
import "../.."

// The card every popup sits in: a dark glass surface, a soft glow of the accent color at the top, a fine highlight
// along the top edge. Popups that fade out before their window goes away set `shown` from the service state.
Rectangle {
    id: root

    property var colors: ServiceColors
    readonly property var cfg: Config
    readonly property var pcfg: Appearance.ui.popup

    property real radiusSize: pcfg.cornerRadius
    property real backgroundOpacity: pcfg.backgroundOpacity
    property int contentMargin: pcfg.contentMargin
    property int contentSpacing: pcfg.contentSpacing

    property bool shown: true
    // Compact popups start as just the search field: no card until there is content.
    property bool framed: true

    default property alias content: layout.data

    implicitHeight: layout.implicitHeight + contentMargin * 2

    function a(c, x) {
        return Qt.rgba(c.r, c.g, c.b, x);
    }

    radius: radiusSize
    clip: true

    layer.enabled: true
    layer.smooth: true

    // Compact popups fade their frame in with the result instead of snapping
    // a border on. Every transition here uses the shared Material3 animation
    // values, matching notification and control-center cards.
    color: root.framed ? a(colors.surfaceContainer, backgroundOpacity) : "transparent"
    Behavior on color {
        ColorAnimation {
            duration: ComponentMaterial3Anim.presets.standard.duration
            easing.type: ComponentMaterial3Anim.presets.standard.easing
        }
    }

    border.width: pcfg.borderWidth
    border.color: root.framed ? a(colors.outlineVariant, Appearance.stateOpacity.onSurfaceStrong) : a(colors.outlineVariant, 0)
    Behavior on border.color {
        ColorAnimation {
            duration: ComponentMaterial3Anim.presets.standard.duration
            easing.type: ComponentMaterial3Anim.presets.standard.easing
        }
    }

    opacity: shown ? 1 : 0
    scale: shown ? 1 : ComponentMaterial3Anim.scale.pressed
    transform: Translate {
        y: root.shown ? 0 : -Appearance.space.relaxed
        Behavior on y {
            NumberAnimation {
                duration: ComponentMaterial3Anim.presets.standard.duration
                easing.type: ComponentMaterial3Anim.presets.standard.easing
            }
        }
    }
    Behavior on opacity {
        NumberAnimation {
            duration: ComponentMaterial3Anim.presets.standard.duration
            easing.type: ComponentMaterial3Anim.presets.standard.easing
        }
    }
    Behavior on scale {
        NumberAnimation {
            duration: ComponentMaterial3Anim.presets.standard.duration
            easing.type: ComponentMaterial3Anim.presets.standard.easing
        }
    }

    // The glow of the accent color, strongest at the top
    Rectangle {
        opacity: root.framed ? 1 : 0
        Behavior on opacity {
            NumberAnimation {
                duration: ComponentMaterial3Anim.presets.standard.duration
                easing.type: ComponentMaterial3Anim.presets.standard.easing
            }
        }
        anchors.fill: parent
        radius: root.radius
        gradient: Gradient {
            GradientStop {
                position: 0.0
                color: root.a(colors.primary, Appearance.stateOpacity.accentWhisper)
            }
            GradientStop {
                position: 0.45
                color: root.a(colors.primary, Appearance.stateOpacity.accentFaintest)
            }
            GradientStop {
                position: 1.0
                color: root.a(colors.primary, 0.0)
            }
        }
    }

    // The fine highlight along the top edge
    Rectangle {
        opacity: root.framed ? 1 : 0
        Behavior on opacity {
            NumberAnimation {
                duration: ComponentMaterial3Anim.presets.standard.duration
                easing.type: ComponentMaterial3Anim.presets.standard.easing
            }
        }
        x: root.radius * 0.8
        y: 1
        width: parent.width - root.radius * 1.6
        height: 1
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop {
                position: 0.0
                color: root.a(colors.surfaceContent, 0.0)
            }
            GradientStop {
                position: 0.5
                color: root.a(colors.surfaceContent, Appearance.stateOpacity.dragged)
            }
            GradientStop {
                position: 1.0
                color: root.a(colors.surfaceContent, 0.0)
            }
        }
    }

    ColumnLayout {
        id: layout

        anchors.fill: parent
        anchors.margins: root.contentMargin

        spacing: root.contentSpacing
    }
}
