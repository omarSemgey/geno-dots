import QtQuick
import "../.."

// The real shell, not a drawing of it: the same components the live shell uses,
// instantiated with the candidate wallpaper palette. One scaled stage keeps every
// surface in the same coordinate system, so nothing drifts when `u` changes.
Item {
    id: root

    readonly property var cfg: Config
    property var theme // the palette to preview (an injected PaletteState)
    property real u: 1

    readonly property real scaleFactor: Math.max(0.01, root.u)
    readonly property int gap: Appearance.space.normal

    // Static data for surfaces that would otherwise be driven by live services.
    readonly property var demoEntries: [
        {
            name: "Firefox",
            glyph: "󰈹",
            comment: "Web browser"
        },
        {
            name: "Terminal",
            glyph: "󰧨",
            comment: "Terminal"
        },
        {
            name: "Files",
            glyph: "󰉋",
            comment: "File manager"
        },
        {
            name: "Settings",
            glyph: "󰓅",
            comment: "Settings"
        }
    ]
    readonly property var demoNotification: ({
            appName: "Notifications",
            summary: "New colors",
            body: "This is how it would look",
            appIcon: "",
            image: "",
            urgency: 1,
            time: new Date(),
            id: 0,
            actions: []
        })

    // ---------- Bar: native size, full width, flush with the top ----------
    // The live bar is not scaled by the preview's `u`, so neither is this one.
    ModuleBar {
        id: bar
        anchors {
            left: parent.left
            right: parent.right
            top: parent.top
        }
        height: cfg.bar.height
        colors: root.theme
        enabled: false
    }

    // Everything else is laid out in design pixels and scaled as one picture.
    Item {
        id: stage
        y: cfg.bar.height
        width: root.width / root.scaleFactor
        height: (root.height - cfg.bar.height) / root.scaleFactor
        transform: Scale {
            xScale: root.scaleFactor
            yScale: root.scaleFactor
            origin.x: 0
            origin.y: 0
        }

        // ---------- Notification popup: top-left under the bar ----------
        ModuleNotificationPopupView {
            id: notification
            x: cfg.notifications.margin
            y: cfg.notifications.margin
            colors: root.theme
            notification: root.demoNotification
            interactive: false
            enabled: false
        }

        // ---------- Volume OSD: top-right, directly under the bar ----------
        ModuleVolumeOsdView {
            id: osd
            anchors.right: parent.right
            anchors.rightMargin: Appearance.ui.osd.marginRight
            y: Appearance.ui.osd.marginTop
            width: Appearance.ui.osd.width
            height: Appearance.ui.osd.height
            colors: root.theme
            showing: true
            value: 60
            interactive: false
            enabled: false
        }

        // ---------- Control center: right side, below the OSD so both are visible ----------
        ModuleControlCenterView {
            id: controlCenter
            anchors.right: parent.right
            anchors.rightMargin: cfg.controlCenter.margin
            y: osd.y + osd.height + root.gap
            width: cfg.controlCenter.width
            height: Math.min(cfg.controlCenter.maxHeight, stage.height - y - cfg.controlCenter.margin)
            colors: root.theme
            shouldShow: true
            enabled: false
        }

        // ---------- Omnibox: centered in the preview ----------
        ModuleOmniboxView {
            id: omnibox
            anchors.horizontalCenter: parent.horizontalCenter
            y: Math.max(root.gap, (stage.height - height) / 2)
            width: cfg.omnibox.width
            height: Math.min(cfg.omnibox.height, stage.height * 0.72)
            colors: root.theme
            entries: root.demoEntries
            interactive: false
            enabled: false
        }
    }
}
