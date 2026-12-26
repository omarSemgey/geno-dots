import QtQuick 6.10
import Quickshell
import Quickshell.Services.Notifications
import Quickshell.Wayland
import "../.."

PanelWindow {
    id: root

    property var colors: ServiceColors
    readonly property var notifs: ServiceNotifs
    readonly property var cfg: Config
    readonly property var ncfg: cfg.notifications

    readonly property real swipeThreshold: ncfg.swipeThreshold

    anchors {
        top: true
        right: true
    }
    margins {
        top: ncfg.margin
        right: ncfg.margin
    }

    visible: notifs.popupModel.count > 0
    color: "transparent"
    implicitWidth: ncfg.popupWidth

    // Constant window height: resizing a layer-shell window every frame while
    // a card animates makes the compositor reposition it, which is the visible
    // flinch/jitter. Only the input mask follows the real content height.
    implicitHeight: ncfg.popupWindowHeight

    mask: Region {
        item: notifColumn
    }

    Column {
        id: notifColumn
        width: parent.width
        spacing: root.ncfg.spacing

        // Delegate heights are animated via `collapse` on both entry and exit, so
        // siblings glide to their new positions through layout alone. A `move`
        // Transition here re-fires every frame during that height animation and
        // makes the remaining cards jitter and chase their target.
        Repeater {
            model: root.notifs.popupModel

            ModuleNotificationPopupView {
                required property string nid

                notification: root.notifs.notificationMap[nid]
                colors: root.colors
                interactive: true
            }
        }
    }
}
