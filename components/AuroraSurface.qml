import QtQuick 6.10
import ".."

Item {
    id: root

    property var colors: ServiceColors
    readonly property var cfg: Config

    property color color: colors.surfaceContainer

    property color strokeColor: colors.outlineVariant
    property color accentColor: colors.primary
    property color shadowColor: colors.shadow
    property real radius: Appearance.shape.panel
    property real borderWidth: Appearance.border.standard
    property int elevation: 2
    property real accentOpacity: Appearance.stateOpacity.highlight
    property real highlightOpacity: Appearance.stateOpacity.hover
    property bool hovered: false
    property bool highlighted: false
    property bool clipContent: true

    default property alias content: contentItem.data
    readonly property alias backgroundItem: surface

    implicitWidth: contentItem.implicitWidth
    implicitHeight: contentItem.implicitHeight

    readonly property color resolvedSurfaceColor: root.highlighted ? colors.surfaceContainerHighest : root.hovered ? colors.surfaceContainerHigh : root.color
    readonly property color resolvedBorderColor: root.highlighted ? Qt.rgba(root.accentColor.r, root.accentColor.g, root.accentColor.b, Appearance.stateOpacity.hoverStrong) : root.hovered ? Qt.rgba(colors.outline.r, colors.outline.g, colors.outline.b, Appearance.stateOpacity.soft) : root.strokeColor
    readonly property real stateLayerOpacity: root.highlighted ? root.accentOpacity : root.hovered ? root.highlightOpacity : 0

    ComponentElevation {
        level: root.highlighted ? root.elevation + 2 : root.hovered ? root.elevation + 1 : root.elevation
        target: surface
        radius: surface.radius
        shadowColor: Qt.rgba(root.shadowColor.r, root.shadowColor.g, root.shadowColor.b, root.highlighted ? Appearance.stateOpacity.shadowStrong : Appearance.stateOpacity.selected)
    }

    Rectangle {
        id: surface
        anchors.fill: parent
        radius: root.radius
        color: root.resolvedSurfaceColor
        border.width: root.borderWidth
        border.color: root.resolvedBorderColor
        clip: root.clipContent

        Behavior on color {
            ColorAnimation {
                duration: ComponentMaterial3Anim.presets.crossfade.duration
                easing.type: ComponentMaterial3Anim.presets.standard.easing
            }
        }

        Behavior on border.color {
            ColorAnimation {
                duration: ComponentMaterial3Anim.presets.standard.duration
                easing.type: ComponentMaterial3Anim.presets.standard.easing
            }
        }

        Rectangle {
            anchors.fill: parent
            anchors.margins: root.borderWidth
            radius: Math.max(0, parent.radius - root.borderWidth)
            color: Qt.rgba(root.accentColor.r, root.accentColor.g, root.accentColor.b, root.stateLayerOpacity)
            opacity: root.stateLayerOpacity > 0 ? 1 : 0

            Behavior on color {
                ColorAnimation {
                    duration: ComponentMaterial3Anim.presets.standard.duration
                    easing.type: ComponentMaterial3Anim.presets.standard.easing
                }
            }
        }

        Item {
            id: contentItem
            anchors.fill: parent
        }
    }
}
