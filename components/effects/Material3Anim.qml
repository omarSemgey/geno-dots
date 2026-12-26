pragma Singleton
import QtQuick
import "../.."

// The single animation system for the shell. Every duration, easing curve and
// scale comes from config/appearance.json through Config.qml, so changing one
// value changes the whole shell. `ms`, `bezier`, `ease` and `sc` are the safe
// lookups: an unknown key falls back instead of producing an invalid binding.
QtObject {
    id: root

    readonly property var cfg: Config
    readonly property var duration: cfg.anim.duration
    readonly property var curve: cfg.anim.curve
    readonly property var easing: cfg.anim.easing
    readonly property var scale: cfg.anim.scale
    readonly property var opacity: cfg.stateOpacity

    // Feature-level durations still live in their own config groups, but are
    // exposed here so consumers only ever talk to the animation system.
    readonly property var feature: ({
            popup: cfg.ui.popup.animationDuration,
            popupScale: cfg.ui.popup.scaleDuration,
            popupSlide: cfg.ui.popup.slideDuration,
            listHighlight: cfg.ui.popup.listHighlightMoveDuration,
            osd: cfg.ui.osd.animationDuration,
            controlCenter: cfg.controlCenter.animationDuration,
            notificationEntry: cfg.notifications.entryAnimationDuration,
            notificationExit: cfg.notifications.exitAnimationDuration,
            wallpaperPreview: cfg.wallpaperSelector.previewTransitionMs,
            barPopupOpen: cfg.bar.popup.openAnimationDuration,
            barPopupScale: cfg.bar.popup.scaleCloseDuration,
            barPopupOpacity: cfg.bar.popup.opacityCloseDuration,
            barPopupPause: cfg.bar.popup.closePauseDuration,
            workspace: cfg.bar.workspaces.animationDuration
        })

    function ms(key) {
        return duration[key] ?? duration.standard;
    }
    function bezier(key) {
        return curve[key] ?? curve.standard;
    }
    function ease(key) {
        return easing[key] ?? easing.standard;
    }
    function sc(key) {
        return scale[key] ?? 1;
    }

    // ---- Legacy names (kept so nothing breaks; all now config-backed) ----
    readonly property int short1: duration.shortest
    readonly property int short2: duration.quick
    readonly property int short3: duration.short3
    readonly property int short4: duration.standard

    readonly property int medium1: duration.slow
    readonly property int medium2: duration.gentle
    readonly property int medium3: duration.medium3
    readonly property int medium4: duration.extended

    readonly property int long1: duration.long1
    readonly property int long2: duration.long2
    readonly property int long3: duration.long3
    readonly property int long4: duration.xxl

    readonly property int extraLong1: duration.extraLong1
    readonly property int extraLong2: duration.extraLong2
    readonly property int extraLong3: duration.epic
    readonly property int extraLong4: duration.extraLong4

    readonly property var emphasized: curve.emphasized
    readonly property var emphasizedDecelerate: curve.emphasizedDecel
    readonly property var emphasizedAccelerate: curve.emphasizedAccel

    readonly property var standard: curve.standard
    readonly property var standardDecelerate: curve.standardDecel
    readonly property var standardAccelerate: curve.standardAccel

    readonly property var expressiveDecelerate: curve.expressiveDecelerate
    readonly property var expressiveAccelerate: curve.expressiveAccelerate
    readonly property var expressiveSpatial: curve.expressiveSpatial

    readonly property var springBounce: curve.springExpressive
    readonly property var springGentle: curve.springGentle

    readonly property real hoverOpacity: opacity.hover
    readonly property real focusOpacity: opacity.focus
    readonly property real pressedOpacity: opacity.pressed
    readonly property real draggedOpacity: opacity.dragged
    readonly property real disabledOpacity: opacity.disabled
    readonly property real disabledContainerOpacity: opacity.disabledContainer

    readonly property real pressedScale: scale.pressed
    readonly property real hoverScale: scale.hover
    readonly property real bouncePeakScale: scale.bouncePeak
}
