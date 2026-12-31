import QtQuick
import QtQuick.Controls
import "../.."

// A list whose selection is one highlight that slides from row to row (instead of every row changing color).
// Set `currentIndex` to the selected row, and use ComponentPopupItem for the rows.
ListView {
    id: list

    property var colors: ServiceColors
    readonly property var cfg: Config
    readonly property var pcfg: Appearance.ui.popup

    function a(c, x) {
        return Qt.rgba(c.r, c.g, c.b, x);
    }

    clip: true
    spacing: pcfg.listSpacing
    boundsBehavior: Flickable.StopAtBounds

    highlightFollowsCurrentItem: true
    highlightMoveDuration: pcfg.listHighlightMoveDuration
    highlightResizeDuration: pcfg.listHighlightMoveDuration

    highlight: Item {
        width: ListView.view ? ListView.view.width : 0
        height: ListView.view && ListView.view.currentItem ? ListView.view.currentItem.height : 0
        Behavior on height {
            NumberAnimation {
                duration: ComponentMaterial3Anim.feature.listHighlight
                easing.type: ComponentMaterial3Anim.presets.quick.easing
            }
        }

        Rectangle {
            anchors.fill: parent
            radius: list.pcfg.listHighlightRadius
            color: list.a(colors.primary, Appearance.stateOpacity.accentContainer)
            border.width: Appearance.border.standard
            border.color: list.a(colors.primary, Appearance.stateOpacity.borderHover)
        }

        Rectangle {
            x: list.pcfg.listItemX
            anchors.verticalCenter: parent.verticalCenter
            width: list.pcfg.listIndicatorWidth
            height: Math.min(list.pcfg.listIndicatorHeight, parent.height - list.pcfg.listIndicatorMargin)
            radius: list.pcfg.listIndicatorRadius
            color: colors.primary
        }
    }

    ScrollBar.vertical: ScrollBar {
        id: bar
        policy: ScrollBar.AsNeeded
        implicitWidth: Appearance.ui.popup.listIndicatorWidth
        background: Item {}
        contentItem: Rectangle {
            implicitWidth: Appearance.ui.popup.listIndicatorInactiveWidth
            radius: Appearance.ui.popup.scrollBarRadius
            color: list.a(colors.surfaceContent, bar.pressed ? 0.5 : 0.28)
            opacity: bar.active ? 1 : 0
            Behavior on opacity {
                NumberAnimation {
                    duration: ComponentMaterial3Anim.presets.standard.duration
                    easing.type: ComponentMaterial3Anim.presets.standard.easing
                }
            }
        }
    }
}
