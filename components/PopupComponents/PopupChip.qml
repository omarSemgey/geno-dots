import QtQuick 6.10
import QtQuick.Layouts 6.10
import "../.."

// Small pill for filters and toggles. `tone` is the accent it lights up with when active;
// `dotted` puts a little dot of that tone before the label, `count` a quiet number after it.
Rectangle {
    id: root

    property var colors: ServiceColors
    readonly property var cfg: Config

    property string label: ""
    property int count: -1          // -1 hides the counter
    property color tone: colors.primary
    property bool active: false
    property bool dotted: false

    signal clicked

    function a(c, x) {
        return Qt.rgba(c.r, c.g, c.b, x);
    }

    implicitHeight: 28
    implicitWidth: row.implicitWidth + 22
    radius: height / 2

    color: root.active ? a(root.tone, Appearance.stateOpacity.selected) : mouse.containsMouse ? a(colors.surfaceContent, Appearance.stateOpacity.hover) : a(colors.surfaceContent, Appearance.stateOpacity.whisper)
    border.width: Appearance.border.standard
    border.color: root.active ? a(root.tone, Appearance.stateOpacity.selectedBorder) : a(colors.surfaceContent, Appearance.stateOpacity.hover)

    Behavior on color {
        ColorAnimation {
            duration: ComponentMaterial3Anim.presets.micro.duration
            easing.type: ComponentMaterial3Anim.presets.standard.easing
        }
    }

    RowLayout {
        id: row

        anchors.centerIn: parent
        spacing: Appearance.space.tight
        Rectangle {
            visible: root.dotted
            Layout.preferredWidth: 7
            Layout.preferredHeight: 7
            radius: 3.5
            color: root.tone
            opacity: root.active ? 1 : Appearance.stateOpacity.subtle
        }

        Text {
            text: root.label
            font.family: Appearance.fontFamily
            font.pixelSize: Appearance.typography.bodySmall.size
            font.weight: root.active ? Font.DemiBold : Font.Medium
            color: root.active ? root.tone : a(colors.surfaceContent, Appearance.stateOpacity.soft)
        }

        Text {
            visible: root.count >= 0
            text: root.count
            font.family: Appearance.fontFamily
            font.pixelSize: Appearance.typography.caption.size
            font.weight: Font.Medium
            color: root.active ? a(root.tone, Appearance.stateOpacity.onSurfaceStrong) : a(colors.surfaceVariantContent, Appearance.stateOpacity.muted)
        }
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
