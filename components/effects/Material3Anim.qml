pragma Singleton
import QtQuick
import "../.."

// The single animation system for the shell. Every duration, easing curve and
// scale comes from config/appearance.json through Config.qml. Components own
// their state; this singleton owns only reusable motion policy.
QtObject {
    id: root

    readonly property bool enabled: Config.anim.enabled

    readonly property var scale: enabled ? Config.anim.scale : ({
        pressed: 1.0,
        hover: 1.0,
        bouncePeak: 1.0,
        popupOpen: 1.0,
        full: 1.0
    })

    readonly property var presets: {
        const source = Config.anim.presets;
        const result = {};
        for (const name of Object.keys(source)) {
            const preset = source[name];
            result[name] = Object.assign({}, preset, {
                duration: enabled ? preset.duration : 0
            });
        }
        return result;
    }

    // Semantic policy used by every animated component. Component state stays
    // local; this singleton supplies only reusable timing and curve decisions.
    // Turning motion off sets durations to zero; it never delays an action.
    function preset(name) {
        return presets[name] ?? presets.standard;
    }

    function _duration(value) {
        return enabled ? value : 0;
    }

    // Feature-specific durations remain separately configurable because they
    // are established behavior, but the global motion switch still governs all.
    readonly property var feature: ({
            listHighlight: _duration(Appearance.ui.popup.listHighlightMoveDuration),
            osd: _duration(Appearance.ui.osd.animationDuration),
            controlCenter: _duration(Config.controlCenter.animationDuration),
            notificationEntry: _duration(Config.notifications.entryAnimationDuration),
            notificationExit: _duration(Config.notifications.exitAnimationDuration),
            wallpaperPreview: _duration(Config.wallpaperSelector.previewTransitionMs),
            barPopupOpen: _duration(Config.bar.popup.openAnimationDuration),
            barPopupScale: _duration(Config.bar.popup.scaleCloseDuration),
            barPopupOpacity: _duration(Config.bar.popup.opacityCloseDuration),
            barPopupPause: _duration(Config.bar.popup.closePauseDuration),
            workspace: _duration(Config.bar.workspaces.animationDuration),
            batteryChargingPulse: _duration(Config.bar.battery.chargingPulseDuration),
            batteryLowPulse: _duration(Config.bar.battery.lowPulseDuration),
            ripple: _duration(Config.anim.feature.ripple)
        })
}
