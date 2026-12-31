import Quickshell
import QtQuick 6.10
import QtQuick.Layouts 6.10
import QtQuick.Effects
import "../../.."

Rectangle {
    id: root

    property int workspaceId: 1
    property bool isActive: false
    property bool isOccupied: false
    property var apps: []

    signal clicked

    readonly property var cfg: Config
    readonly property var wcfg: cfg.bar.workspaces
    property var colors: ServiceColors

    readonly property color fg: isActive ? colors.primaryContent : colors.surfaceContent

    implicitWidth: isActive ? Math.max(32, content.implicitWidth + 10) : isOccupied ? Math.max(22, content.implicitWidth + 8) : wcfg.indicatorSize + 2
    width: implicitWidth
    implicitHeight: isOccupied || isActive ? wcfg.workspaceSize - 2 : wcfg.indicatorSize + 2
    radius: height / 2
    scale: 1
    color: isActive ? colors.primary : Qt.rgba(colors.surfaceContent.r, colors.surfaceContent.g, colors.surfaceContent.b, isOccupied ? Appearance.stateOpacity.occupied : Appearance.stateOpacity.border)

    Behavior on scale {
        NumberAnimation {
            duration: ComponentMaterial3Anim.feature.workspace
            easing.type: ComponentMaterial3Anim.presets.standard.easing
        }
    }
    Behavior on width {
        NumberAnimation {
            duration: ComponentMaterial3Anim.feature.workspace
            easing.type: ComponentMaterial3Anim.presets.standard.easing
        }
    }
    Behavior on color {
        ColorAnimation {
            duration: ComponentMaterial3Anim.feature.workspace
            easing.type: ComponentMaterial3Anim.presets.standard.easing
        }
    }

    RowLayout {
        id: content
        anchors.centerIn: parent
        spacing: cfg.bar.indicators.workspaceSpacing
        visible: isOccupied || isActive

        Repeater {
            model: root.apps

            delegate: Item {
                id: appItem
                required property string modelData
                readonly property string glyph: ServiceHypr.appIcon(modelData)

                implicitWidth: cfg.bar.indicators.pillSize
                implicitHeight: cfg.bar.indicators.pillSize

                Text {
                    anchors.centerIn: parent
                    visible: appItem.glyph !== ""
                    text: appItem.glyph
                    font.family: root.wcfg.fontFamily
                    font.pixelSize: root.wcfg.fontPixelSize
                    color: root.fg
                }
            }
        }

        Text {
            text: root.workspaceId
            font.family: root.wcfg.fontFamily
            font.pixelSize: root.wcfg.emptyFontPixelSize
            font.weight: Font.Bold
            color: root.fg
        }
    }

    Rectangle {
        visible: isActive
        anchors.fill: parent
        anchors.margins: cfg.bar.workspaces.indicatorMargin
        radius: parent.radius + 3
        color: "transparent"
        border.width: Appearance.border.emphasis
        border.color: Qt.rgba(colors.primary.r, colors.primary.g, colors.primary.b, Appearance.stateOpacity.scrim)
    }

    MouseArea {
        anchors.fill: parent
        anchors.margins: cfg.bar.workspaces.pillMargin
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
        onEntered: if (!isActive)
            root.scale = root.wcfg.hoverScale
        onExited: root.scale = 1
        onPressed: root.scale = root.wcfg.pressScale
        onReleased: root.scale = 1
    }
}
