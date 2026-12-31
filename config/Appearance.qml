pragma Singleton

import Quickshell
import ".."

// Public design-token facade. Config owns loading/defaults and the established
// per-module dimensions; this singleton gives QML a stable, semantic API.
// Dynamic wallpaper colours are exposed through ServiceColors, not frozen here.
Singleton {
    readonly property real opacity: Config.opacity
    readonly property string fontFamily: Config.fontFamily
    readonly property string materialIconFont: Config.materialIconFont
    // Feature palette is intentionally separate from wallpaper-derived
    // ServiceColors; the music player keeps its established cream/accent look.
    readonly property var palette: Config.palette

    readonly property var rounding: Config.rounding
    readonly property var spacing: Config.spacing
    readonly property var margins: Config.margins
    readonly property var padding: Config.padding
    readonly property var radius: Config.radius
    readonly property var font: Config.font
    readonly property var typography: Config.typography
    readonly property var anim: Config.anim
    readonly property var transparency: Config.transparency
    readonly property var stateOpacity: Config.stateOpacity

    // Component-specific dimensions remain grouped by component in Config.ui;
    // Appearance is the shared access point used by QML presentation code.
    readonly property var ui: ({
        popup: Config.ui.popup,
        osd: Config.ui.osd,
        window: Config.ui.window,
        panel: Config.ui.panel,
        controlCenter: Config.ui.controlCenter,
        bar: ({
            islands: Config.bar.islands,
            indicators: Config.bar.indicators,
            networkPanel: Config.bar.networkPanel
        }),
        musicPlayer: ({
            bodyFont: Config.musicPlayer.bodyFont,
            buttonHeight: Config.musicPlayer.buttonHeight,
            buttonPaddingX: Config.musicPlayer.buttonPaddingX,
            fieldHeight: Config.musicPlayer.fieldHeight,
            fieldPaddingX: Config.musicPlayer.fieldPaddingX,
            listRowRadius: Config.musicPlayer.listRowRadius,
            accentLightenStrong: Config.musicPlayer.accentLightenStrong
        })
    })

    // Semantic aliases preserve the existing visual scale while explaining
    // intent. They do not impose identical layouts on distinct modules.
    readonly property var space: ({
        micro: Config.spacing.micro,
        tiny: Config.spacing.tiny,
        tight: Config.margins.xs,
        compact: Config.spacing.small,
        cozy: Config.margins.s,
        normal: Config.spacing.medium,
        relaxed: Config.spacing.large,
        section: Config.spacing.huge
    })

    readonly property var shape: ({
        compact: Config.radius.xs,
        keycap: Config.radius.keycap,
        control: Config.radius.s,
        card: Config.radius.m,
        panel: Config.radius.l,
        hero: Config.radius.xl,
        pill: Config.radius.full,
        soft: Config.rounding.small,
        rounded: Config.rounding.medium,
        roundedLarge: Config.rounding.large
    })

    readonly property var border: Config.border

}
