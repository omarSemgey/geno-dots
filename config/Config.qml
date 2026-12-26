pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: root

    // --- JSON data (full files + optional user.json overrides) ---
    property var rawAppearanceData: ({})
    property var rawBarData: ({})
    property var rawUiData: ({})
    property var rawModulesData: ({})
    property var rawNotificationsData: ({})
    property var rawPathsData: ({})
    property var rawServicesData: ({})
    property var rawColorsData: ({})
    property var userData: ({})

    // user.json is grouped by purpose. _normalizeUserData maps those friendly
    // groups onto the layout of the source JSON files before merging.
    readonly property var effectiveUserData: _normalizeUserData(userData)

    readonly property var appearanceData: _deepMerge(rawAppearanceData, effectiveUserData.appearance)
    readonly property var barData: _deepMerge(rawBarData, effectiveUserData.bar)
    readonly property var uiData: _deepMerge(rawUiData, effectiveUserData.ui)
    readonly property var modulesData: _deepMerge(rawModulesData, effectiveUserData.modules)
    readonly property var notificationsData: _deepMerge(rawNotificationsData, effectiveUserData.notifications)
    readonly property var pathsData: _deepMerge(rawPathsData, effectiveUserData.paths)
    readonly property var servicesData: _deepMerge(rawServicesData, effectiveUserData.services)

    // The live matugen theme. ServiceColors applies this to the singleton
    // palette; it is plain JSON under config/ like every other config file.
    readonly property var colors: rawColorsData

    function _expandHome(p) {
        if (!p || typeof p !== "string")
            return p;
        if (p.startsWith("~/"))
            return `${Quickshell.env("HOME")}/${p.slice(2)}`;
        return p;
    }

    function _cfgHome() {
        const home = Quickshell.env("HOME");
        const xdg = Quickshell.env("XDG_CONFIG_HOME");
        return (xdg && xdg.length > 0) ? xdg : `${home}/.config`;
    }

    // Recursively overlay user.json onto a full config file. Arrays are replaced
    // wholesale, and _comment keys are documentation only.
    function _deepMerge(base, override) {
        if (!override || typeof override !== "object" || Array.isArray(override))
            return base ?? {};
        const out = Object.assign({}, base ?? {});
        for (const key of Object.keys(override)) {
            if (key.startsWith("_"))
                continue;
            const ov = override[key];
            const bv = out[key];
            if (ov && typeof ov === "object" && !Array.isArray(ov) && bv && typeof bv === "object" && !Array.isArray(bv))
                out[key] = _deepMerge(bv, ov);
            else if (ov !== undefined)
                out[key] = ov;
        }
        return out;
    }

    function _mergeSection(out, section, value) {
        if (value && typeof value === "object" && !Array.isArray(value))
            out[section] = _deepMerge(out[section] ?? {}, value);
    }

    function _mapKeys(source, mapping, target) {
        if (!source || typeof source !== "object" || Array.isArray(source))
            return;
        for (const key of Object.keys(source)) {
            if (key.startsWith("_"))
                continue;
            const dest = mapping[key] ?? key;
            if (dest && source[key] !== undefined)
                target[dest] = source[key];
        }
    }

    // Return a copy with friendly user.json names translated back to the
    // canonical names the config files and views use.
    function _renameKeys(source, mapping) {
        if (!source || typeof source !== "object" || Array.isArray(source))
            return source;
        const out = {};
        for (const key of Object.keys(source)) {
            if (key.startsWith("_"))
                continue;
            out[mapping[key] ?? key] = source[key];
        }
        return out;
    }

    // Translate the semantic user.json layout into the source-file layout.
    // Old group names remain accepted so hand-added live keys keep working.
    function _normalizeUserData(d) {
        const src = d && typeof d === "object" ? d : {};
        const out = {};

        const appearance = Object.assign({}, src.appearance ?? {});
        if (appearance.musicListBackgroundOpacity !== undefined) {
            appearance.opacity = appearance.musicListBackgroundOpacity;
            delete appearance.musicListBackgroundOpacity;
        }
        if (appearance.animation) {
            const animation = Object.assign({}, appearance.animation);
            if (animation.durations) {
                animation.duration = animation.durations;
                delete animation.durations;
            }
            appearance.anim = animation;
            delete appearance.animation;
        }
        if (appearance.radius)
            appearance.radius = _renameKeys(appearance.radius, {
                extraSmall: "xs",
                medium: "m",
                large: "l",
                extraLarge: "xl"
            });
        _mergeSection(out, "appearance", appearance);
        _mergeSection(out, "bar", src.bar);
        _mergeSection(out, "notifications", src.notifications);
        _mergeSection(out, "paths", src.paths);
        _mergeSection(out, "services", src.services);
        _mergeSection(out, "modules", src.modules);
        _mergeSection(out, "ui", src.ui);

        // Control center widget names -> flat ui.json controlCenter keys.
        if (src.controlCenter && typeof src.controlCenter === "object") {
            const cc = {};
            for (const key of Object.keys(src.controlCenter)) {
                if (key === "_comment" || key === "widgets")
                    continue;
                cc[key] = src.controlCenter[key];
            }
            const widgetMaps = {
                header: {
                    cardHeight: "headerCardHeight",
                    headerCardHeight: "headerCardHeight",
                    avatarSize: "headerAvatarLarge",
                    profileAvatarSize: "headerAvatarLarge",
                    avatarRadius: "headerAvatarLargeRadius",
                    profileAvatarRadius: "headerAvatarLargeRadius",
                    timeSize: "headerTimeSize",
                    timeFontSize: "headerTimeSize",
                    dateSize: "headerDateSize",
                    dateFontSize: "headerDateSize",
                    subNameSize: "headerSubNameSize",
                    quoteFontSize: "headerSubNameSize",
                    sleepButtonSize: "sleepButtonSize",
                    sleepButtonRadius: "sleepButtonRadius",
                    sleepButtonIconSize: "sleepButtonIconSize",
                    sleepButtonIconHorizontalOffset: "sleepButtonIconHorizontalOffset"
                },
                quickSettings: {
                    toggleSize: "toggleSize",
                    buttonSize: "toggleSize",
                    toggleRadius: "toggleRadius",
                    buttonRadius: "toggleRadius",
                    toggleIconSize: "toggleIconSize",
                    buttonIconSize: "toggleIconSize",
                    sliderHeight: "sliderHeight",
                    sliderTrackHeight: "sliderHeight",
                    sliderRadius: "sliderRadius",
                    sliderTrackRadius: "sliderRadius",
                    cardHeight: "toggleCardHeight",
                    iconExtra: "toggleIconExtra",
                    buttonIconExtra: "toggleIconExtra",
                    statusSize: "toggleStatusSize",
                    statusFontSize: "toggleStatusSize"
                },
                stats: {
                    height: "statsHeight",
                    cardHeight: "statsHeight",
                    iconSize: "statsIconSize",
                    trackHeight: "statsTrackHeight",
                    progressTrackHeight: "statsTrackHeight",
                    trackRadius: "statsTrackRadius",
                    progressTrackRadius: "statsTrackRadius",
                    spacing: "statsSpacing",
                    contentSpacing: "statsSpacing",
                    dividerHeight: "statsDividerHeight"
                },
                media: {
                    artSize: "mediaArtSize",
                    albumArtSize: "mediaArtSize",
                    artTitleSize: "mediaArtTitleSize",
                    albumArtTitleSize: "mediaArtTitleSize",
                    controlSpacing: "mediaControlSpacing",
                    buttonSpacing: "mediaControlSpacing",
                    subSize: "mediaSubSize",
                    subtitleFontSize: "mediaSubSize",
                    buttonSmall: "mediaButtonSmall",
                    smallButtonSize: "mediaButtonSmall",
                    buttonLarge: "mediaButtonLarge",
                    largeButtonSize: "mediaButtonLarge",
                    listItemHeight: "mediaListItemHeight",
                    listRowHeight: "mediaListItemHeight",
                    rowHeight: "mediaRowHeight",
                    infoRowHeight: "mediaRowHeight",
                    cardMargin: "mediaCardMargin"
                },
                notifications: {
                    cardPadding: "notificationCardPadding",
                    maxHeight: "notificationMaxHeight",
                    maxCardHeight: "notificationMaxHeight",
                    itemMargin: "notificationItemMargin",
                    rowMargin: "notificationItemMargin",
                    emptySize: "notificationEmptySize",
                    emptyStateIconSize: "notificationEmptySize"
                },
                menus: {
                    // Short names are kept for compatibility; the long names
                    // below are the ones documented in user.json.
                    spacing: "menuSpacing",
                    optionHeight: "menuOptionHeight",
                    marginH: "menuMarginH",
                    marginV: "menuMarginV",
                    rowMarginH: "menuRowMarginH",
                    sectionSpacing: "menuSpacing",
                    optionRowHeight: "menuOptionHeight",
                    outerHorizontalMargin: "menuMarginH",
                    outerVerticalMargin: "menuMarginV",
                    optionHorizontalMargin: "menuRowMarginH",
                    selectorSize: "menuSelectorSize",
                    selectorActiveRadius: "menuSelectorActiveRadius",
                    selectorIconSize: "menuSelectorIconSize",
                    selectorTitleSize: "menuSelectorTitleSize",
                    selectorSubtitleSize: "menuSelectorSubtitleSize",
                    selectorChevronSize: "menuSelectorChevronSize",
                    selectorSpacing: "menuSelectorSpacing",
                    selectorTextSpacing: "menuSelectorTextSpacing",
                    selectorHeight: "menuSelectorHeight",
                    expandedHeight: "menuExpandedHeight",
                    optionIconSize: "menuOptionIconSize",
                    optionTextSize: "menuOptionTextSize",
                    optionSpacing: "menuOptionSpacing"
                }
            };
            const widgets = src.controlCenter.widgets ?? {};
            for (const group of Object.keys(widgetMaps))
                _mapKeys(widgets[group], widgetMaps[group], cc);
            _mergeSection(out, "ui", {
                controlCenter: cc
            });
        }

        // One popups group: shared popup styling + each popup widget.
        if (src.popups && typeof src.popups === "object") {
            const popupNames = ["omnibox", "clipboard", "emojies", "keybinds", "translator", "wallpaperSelector", "powermenu"];
            const popupWindowMap = {
                omniboxWidth: "omniboxWidth",
                keybindsHeight: "keybindsHeight",
                width: "omniboxWidth",
                height: "keybindsHeight"
            };
            const uiPopup = {};
            const uiWindow = {};
            const uiPanel = {};
            const modules = {};
            const applyPopupValue = function (key, value) {
                if (key.startsWith("_") || value === undefined)
                    return;
                if (popupNames.indexOf(key) >= 0)
                    _mergeSection(modules, key, value);
                else if (popupWindowMap[key])
                    uiWindow[popupWindowMap[key]] = value;
                else if ((key === "panels" || key === "dropdownPanels") && value && typeof value === "object")
                    _mapKeys(value, {
                        networkDropdownWidth: "networkWidth",
                        networkDropdownHeight: "networkImplicitHeight",
                        bluetoothDropdownHeight: "bluetoothImplicitHeight"
                    }, uiPanel);
                else
                    uiPopup[key] = value;
            };

            for (const key of Object.keys(src.popups)) {
                if (key === "general" || key === "window")
                    continue;
                applyPopupValue(key, src.popups[key]);
            }
            if (src.popups.general && typeof src.popups.general === "object")
                for (const key of Object.keys(src.popups.general))
                    applyPopupValue(key, src.popups.general[key]);
            if (src.popups.window && typeof src.popups.window === "object")
                for (const key of Object.keys(src.popups.window))
                    applyPopupValue(key, src.popups.window[key]);

            _mergeSection(out, "ui", {
                popup: uiPopup,
                window: uiWindow,
                panel: uiPanel
            });
            for (const name of popupNames) {
                if (!modules[name])
                    continue;
                const section = {};
                section[name] = modules[name];
                _mergeSection(out, "modules", section);
            }
        }

        // OSD group: shared visuals/behavior plus one object per OSD.
        if (src.osd && typeof src.osd === "object") {
            const osdUi = {};
            const osdModules = {};
            for (const key of Object.keys(src.osd)) {
                if (key.startsWith("_"))
                    continue;
                const value = src.osd[key];
                if (key === "defaultTimeoutMs" || /TimeoutMs$/.test(key)) {
                    osdModules[key] = value;
                    continue;
                }
                if (value && typeof value === "object" && !Array.isArray(value)) {
                    const group = {};
                    for (const inner of Object.keys(value)) {
                        if (inner.startsWith("_"))
                            continue;
                        if (inner === "timeoutMs" || inner === "displayDurationMs")
                            osdModules[key + "TimeoutMs"] = value[inner];
                        else if (key === "volume" && inner === "max")
                            osdUi.volumeMax = value[inner];
                        else if (key === "brightness" && inner === "max")
                            osdUi.brightnessMax = value[inner];
                        else
                            group[inner] = value[inner];
                    }
                    if (Object.keys(group).length > 0)
                        osdUi[key] = _deepMerge(osdUi[key] ?? {}, group);
                } else {
                    osdUi[key] = value;
                }
            }
            _mergeSection(out, "ui", {
                osd: osdUi
            });
            _mergeSection(out, "modules", {
                osd: osdModules
            });
        }

        // Now Playing and the music library are one player group.
        if (src.player && typeof src.player === "object") {
            const music = {};
            const playerAliases = {
                albumArtAccentLighten: "accentLighten",
                albumArtAccentLightenStrong: "accentLightenStrong",
                shadowDarkenAmount: "shadowDarken",
                accentDarkenAmount: "accentDarken",
                seekStepMilliseconds: "seekStepMs",
                idleTimeoutMilliseconds: "idleTimeoutMs"
            };
            for (const key of Object.keys(src.player)) {
                if (key.startsWith("_"))
                    continue;
                const value = src.player[key];
                if (value && typeof value === "object" && !Array.isArray(value))
                    _mergeSection(music, "musicPlayer", _renameKeys(value, playerAliases));
                else
                    music[key] = value;
            }
            _mergeSection(out, "modules", music);
        }

        return out;
    }

    function _weight(w) {
        if (w === "Bold")
            return Font.Bold;
        if (w === "DemiBold")
            return Font.DemiBold;
        if (w === "Medium")
            return Font.Medium;
        if (w === "Light")
            return Font.Light;
        if (w === "Thin")
            return Font.Thin;
        if (w === "Black")
            return Font.Black;
        return Font.Normal;
    }

    function _easing(e) {
        if (e === "OutQuad")
            return Easing.OutQuad;
        if (e === "InOutQuad")
            return Easing.InOutQuad;
        if (e === "InOutCubic")
            return Easing.InOutCubic;
        if (e === "OutBack")
            return Easing.OutBack;
        if (e === "InOutSine")
            return Easing.InOutSine;
        if (e === "InCubic")
            return Easing.InCubic;
        if (e === "InQuad")
            return Easing.InQuad;
        if (e === "OutCubic")
            return Easing.OutCubic;
        if (e === "OutQuad")
            return Easing.OutQuad;
        if (e === "Linear")
            return Easing.Linear;
        return Easing.OutCubic;
    }

    function _opacity() {
        const v = appearanceData.opacity ?? 0.89;
        const n = Number(v);
        if (!Number.isFinite(n))
            return 0.89;
        return Math.min(1, Math.max(0, n));
    }

    // ============================================================
    //  APPEARANCE
    // ============================================================

    readonly property real opacity: _opacity()
    readonly property string fontFamily: appearanceData.fontFamily ?? "Inter"
    readonly property string materialIconFont: appearanceData.materialIconFont ?? "Material Design Icons"

    readonly property var font: ({
            family: appearanceData.font?.family ?? appearanceData.fontFamily ?? "Inter",
            tiny: appearanceData.font?.tiny ?? 9,
            small: appearanceData.font?.small ?? 10,
            medium: appearanceData.font?.medium ?? 12,
            large: appearanceData.font?.large ?? 14,
            xl: appearanceData.font?.xl ?? 16,
            huge: appearanceData.font?.huge ?? 18,
            title: appearanceData.font?.title ?? 22,
            display: appearanceData.font?.display ?? 26
        })

    readonly property var rounding: ({
            small: appearanceData.rounding?.small ?? 8,
            medium: appearanceData.rounding?.medium ?? 14,
            large: appearanceData.rounding?.large ?? 20,
            full: appearanceData.rounding?.full ?? 9999
        })

    readonly property var radius: ({
            xs: appearanceData.radius?.xs ?? 6,
            s: appearanceData.radius?.s ?? 10,
            m: appearanceData.radius?.m ?? 16,
            l: appearanceData.radius?.l ?? 22,
            xl: appearanceData.radius?.xl ?? 32,
            full: appearanceData.radius?.full ?? 9999
        })

    readonly property var spacing: ({
            tiny: appearanceData.spacing?.tiny ?? 4,
            small: appearanceData.spacing?.small ?? 8,
            medium: appearanceData.spacing?.medium ?? 12,
            large: appearanceData.spacing?.large ?? 16,
            huge: appearanceData.spacing?.huge ?? 24,
            md: appearanceData.spacing?.medium ?? 12,
            lg: appearanceData.spacing?.large ?? 16
        })

    readonly property var margins: ({
            xs: appearanceData.margins?.xs ?? 6,
            s: appearanceData.margins?.s ?? 10,
            m: appearanceData.margins?.m ?? 14,
            l: appearanceData.margins?.l ?? 20,
            xl: appearanceData.margins?.xl ?? 28
        })

    readonly property var padding: ({
            tiny: appearanceData.padding?.tiny ?? 4,
            small: appearanceData.padding?.small ?? 8,
            medium: appearanceData.padding?.medium ?? 12,
            large: appearanceData.padding?.large ?? 16,
            huge: appearanceData.padding?.huge ?? 22
        })

    readonly property var typography: ({
            family: appearanceData.typography?.family ?? "Inter",
            displayLarge: {
                size: appearanceData.typography?.displayLarge?.size ?? 57,
                weight: _weight(appearanceData.typography?.displayLarge?.weight ?? "Normal")
            },
            displayMedium: {
                size: appearanceData.typography?.displayMedium?.size ?? 45,
                weight: _weight(appearanceData.typography?.displayMedium?.weight ?? "Normal")
            },
            displaySmall: {
                size: appearanceData.typography?.displaySmall?.size ?? 36,
                weight: _weight(appearanceData.typography?.displaySmall?.weight ?? "Normal")
            },
            headlineLarge: {
                size: appearanceData.typography?.headlineLarge?.size ?? 32,
                weight: _weight(appearanceData.typography?.headlineLarge?.weight ?? "Normal")
            },
            headlineMedium: {
                size: appearanceData.typography?.headlineMedium?.size ?? 28,
                weight: _weight(appearanceData.typography?.headlineMedium?.weight ?? "Normal")
            },
            headlineSmall: {
                size: appearanceData.typography?.headlineSmall?.size ?? 24,
                weight: _weight(appearanceData.typography?.headlineSmall?.weight ?? "Normal")
            },
            titleLarge: {
                size: appearanceData.typography?.titleLarge?.size ?? 22,
                weight: _weight(appearanceData.typography?.titleLarge?.weight ?? "Normal")
            },
            titleMedium: {
                size: appearanceData.typography?.titleMedium?.size ?? 16,
                weight: _weight(appearanceData.typography?.titleMedium?.weight ?? "Medium")
            },
            titleSmall: {
                size: appearanceData.typography?.titleSmall?.size ?? 14,
                weight: _weight(appearanceData.typography?.titleSmall?.weight ?? "Medium")
            },
            labelLarge: {
                size: appearanceData.typography?.labelLarge?.size ?? 14,
                weight: _weight(appearanceData.typography?.labelLarge?.weight ?? "Medium")
            },
            labelMedium: {
                size: appearanceData.typography?.labelMedium?.size ?? 12,
                weight: _weight(appearanceData.typography?.labelMedium?.weight ?? "Medium")
            },
            labelSmall: {
                size: appearanceData.typography?.labelSmall?.size ?? 11,
                weight: _weight(appearanceData.typography?.labelSmall?.weight ?? "Medium")
            },
            bodyLarge: {
                size: appearanceData.typography?.bodyLarge?.size ?? 16,
                weight: _weight(appearanceData.typography?.bodyLarge?.weight ?? "Normal")
            },
            bodyMedium: {
                size: appearanceData.typography?.bodyMedium?.size ?? 14,
                weight: _weight(appearanceData.typography?.bodyMedium?.weight ?? "Normal")
            },
            bodySmall: {
                size: appearanceData.typography?.bodySmall?.size ?? 12,
                weight: _weight(appearanceData.typography?.bodySmall?.weight ?? "Normal")
            },
            status: {
                size: appearanceData.typography?.status?.size ?? 12,
                weight: _weight(appearanceData.typography?.status?.weight ?? "Medium")
            },
            workspace: {
                size: appearanceData.typography?.workspace?.size ?? 12,
                weight: _weight(appearanceData.typography?.workspace?.weight ?? "Medium")
            },
            section: {
                size: appearanceData.typography?.section?.size ?? 16,
                weight: _weight(appearanceData.typography?.section?.weight ?? "Medium")
            },
            mediumTitle: {
                size: appearanceData.typography?.mediumTitle?.size ?? 18,
                weight: _weight(appearanceData.typography?.mediumTitle?.weight ?? "Medium")
            },
            display: {
                size: appearanceData.typography?.display?.size ?? 26,
                weight: _weight(appearanceData.typography?.display?.weight ?? "Normal")
            },
            caption: {
                size: appearanceData.typography?.caption?.size ?? 10,
                weight: _weight(appearanceData.typography?.caption?.weight ?? "Normal")
            },
            captionLarge: {
                size: appearanceData.typography?.captionLarge?.size ?? 13,
                weight: _weight(appearanceData.typography?.captionLarge?.weight ?? "Normal")
            },
            meta: {
                size: appearanceData.typography?.meta?.size ?? 15,
                weight: _weight(appearanceData.typography?.meta?.weight ?? "Normal")
            },
            cardTitle: {
                size: appearanceData.typography?.cardTitle?.size ?? 17,
                weight: _weight(appearanceData.typography?.cardTitle?.weight ?? "Medium")
            },
            heading: {
                size: appearanceData.typography?.heading?.size ?? 20,
                weight: _weight(appearanceData.typography?.heading?.weight ?? "Medium")
            },
            displayTitle: {
                size: appearanceData.typography?.displayTitle?.size ?? 30,
                weight: _weight(appearanceData.typography?.displayTitle?.weight ?? "Normal")
            },
            selectorTitle: {
                size: appearanceData.typography?.selectorTitle?.size ?? 46,
                weight: _weight(appearanceData.typography?.selectorTitle?.weight ?? "DemiBold")
            },
            emptyState: {
                size: appearanceData.typography?.emptyState?.size ?? 56,
                weight: _weight(appearanceData.typography?.emptyState?.weight ?? "Normal")
            },
            glyph: {
                size: appearanceData.typography?.glyph?.size ?? 18,
                weight: _weight(appearanceData.typography?.glyph?.weight ?? "Normal")
            },
            glyphLarge: {
                size: appearanceData.typography?.glyphLarge?.size ?? 26,
                weight: _weight(appearanceData.typography?.glyphLarge?.weight ?? "Normal")
            }
        })

    readonly property var stateOpacity: ({
            hover: appearanceData.stateOpacity?.hover ?? 0.08,
            focus: appearanceData.stateOpacity?.focus ?? 0.12,
            pressed: appearanceData.stateOpacity?.pressed ?? 0.12,
            dragged: appearanceData.stateOpacity?.dragged ?? 0.16,
            disabled: appearanceData.stateOpacity?.disabled ?? 0.38,
            disabledContainer: appearanceData.stateOpacity?.disabledContainer ?? 0.12,
            highlight: appearanceData.stateOpacity?.highlight ?? 0.10,
            dim: appearanceData.stateOpacity?.dim ?? 0.4,
            muted: appearanceData.stateOpacity?.muted ?? 0.55,
            subtle: appearanceData.stateOpacity?.subtle ?? 0.6,
            soft: appearanceData.stateOpacity?.soft ?? 0.7,
            indicator: appearanceData.stateOpacity?.indicator ?? 0.035,
            medium: appearanceData.stateOpacity?.medium ?? 0.5,
            selected: appearanceData.stateOpacity?.selected ?? 0.18,
            selectedBorder: appearanceData.stateOpacity?.selectedBorder ?? 0.45,
            tile: appearanceData.stateOpacity?.tile ?? 0.12,
            divider: appearanceData.stateOpacity?.divider ?? 0.1,
            border: appearanceData.stateOpacity?.border ?? 0.2,
            scrim: appearanceData.stateOpacity?.scrim ?? 0.25,
            scrimStrong: appearanceData.stateOpacity?.scrimStrong ?? 0.5,
            hoverStrong: appearanceData.stateOpacity?.hoverStrong ?? 0.28,
            shadowStrong: appearanceData.stateOpacity?.shadowStrong ?? 0.24,
            shadowNear: appearanceData.stateOpacity?.shadowNear ?? 0.6,
            shadowFar: appearanceData.stateOpacity?.shadowFar ?? 0.4,
            whisper: appearanceData.stateOpacity?.whisper ?? 0.06,
            faintest: appearanceData.stateOpacity?.faintest ?? 0.04,
            transparent: appearanceData.stateOpacity?.transparent ?? 0.0,
            onSurfaceStrong: appearanceData.stateOpacity?.onSurfaceStrong ?? 0.9,
            focusRing: appearanceData.stateOpacity?.focusRing ?? 0.8,
            accentContainer: appearanceData.stateOpacity?.accentContainer ?? 0.15,
            accentBorder: appearanceData.stateOpacity?.accentBorder ?? 0.3,
            occupied: appearanceData.stateOpacity?.occupied ?? 0.35,
            selectedSoft: appearanceData.stateOpacity?.selectedSoft ?? 0.14,
            surfaceStrong: appearanceData.stateOpacity?.surfaceStrong ?? 0.94,
            surfaceHigh: appearanceData.stateOpacity?.surfaceHigh ?? 0.92,
            borderFocus: appearanceData.stateOpacity?.borderFocus ?? 0.85,
            borderHover: appearanceData.stateOpacity?.borderHover ?? 0.38,
            accentWhisper: appearanceData.stateOpacity?.accentWhisper ?? 0.11,
            accentFaintest: appearanceData.stateOpacity?.accentFaintest ?? 0.025,
            pressedStrong: appearanceData.stateOpacity?.pressedStrong ?? 0.22
        })

    readonly property var transparency: ({
            full: appearanceData.transparency?.full ?? 1.0,
            medium: appearanceData.transparency?.medium ?? 0.68,
            low: appearanceData.transparency?.low ?? 0.42
        })

    readonly property var anim: ({
            duration: {
                instant: appearanceData.anim?.duration?.instant ?? 0,
                subtle: appearanceData.anim?.duration?.subtle ?? 160,
                tiny: appearanceData.anim?.duration?.tiny ?? 60,
                ultraFast: appearanceData.anim?.duration?.ultraFast ?? 60,
                quick: appearanceData.anim?.duration?.quick ?? 100,
                fast: appearanceData.anim?.duration?.fast ?? 120,
                normal: appearanceData.anim?.duration?.normal ?? 180,
                standard: appearanceData.anim?.duration?.standard ?? 200,
                smooth: appearanceData.anim?.duration?.smooth ?? 220,
                medium: appearanceData.anim?.duration?.medium ?? 240,
                slow: appearanceData.anim?.duration?.slow ?? 250,
                slower: appearanceData.anim?.duration?.slower ?? 280,
                gentle: appearanceData.anim?.duration?.gentle ?? 300,
                long: appearanceData.anim?.duration?.long ?? 380,
                extended: appearanceData.anim?.duration?.extended ?? 400,
                xl: appearanceData.anim?.duration?.xl ?? 460,
                xxl: appearanceData.anim?.duration?.xxl ?? 600,
                epic: appearanceData.anim?.duration?.epic ?? 900,
                shortest: appearanceData.anim?.duration?.shortest ?? 50,
                short3: appearanceData.anim?.duration?.short3 ?? 150,
                medium3: appearanceData.anim?.duration?.medium3 ?? 350,
                long1: appearanceData.anim?.duration?.long1 ?? 450,
                long2: appearanceData.anim?.duration?.long2 ?? 500,
                long3: appearanceData.anim?.duration?.long3 ?? 550,
                extraLong1: appearanceData.anim?.duration?.extraLong1 ?? 700,
                extraLong2: appearanceData.anim?.duration?.extraLong2 ?? 800,
                extraLong4: appearanceData.anim?.duration?.extraLong4 ?? 1000,
                colorFade: appearanceData.anim?.duration?.colorFade ?? 500
            },
            curve: {
                standard: appearanceData.anim?.curve?.standard ?? [0.2, 0.0, 0, 1.0, 1.0, 1.0],
                standardDecel: appearanceData.anim?.curve?.standardDecel ?? [0.0, 0.0, 0, 1.0, 1.0, 1.0],
                standardAccel: appearanceData.anim?.curve?.standardAccel ?? [0.3, 0.0, 1, 1.0, 1.0, 1.0],
                emphasizedDecel: appearanceData.anim?.curve?.emphasizedDecel ?? [0.05, 0.7, 0.1, 1.0, 1.0, 1.0],
                emphasizedAccel: appearanceData.anim?.curve?.emphasizedAccel ?? [0.3, 0.0, 0.8, 0.15, 1.0, 1.0],
                springGentle: appearanceData.anim?.curve?.springGentle ?? [0.22, 1.0, 0.36, 1.0, 1.0, 1.0],
                springExpressive: appearanceData.anim?.curve?.springExpressive ?? [0.34, 1.56, 0.64, 1.0, 1.0, 1.0],
                emphasized: appearanceData.anim?.curve?.emphasized ?? [0.2, 0.0, 0, 1.0, 1.0, 1.0],
                expressiveDecelerate: appearanceData.anim?.curve?.expressiveDecelerate ?? [0.0, 0.0, 0.0, 1.0, 1.0, 1.0],
                expressiveAccelerate: appearanceData.anim?.curve?.expressiveAccelerate ?? [0.4, 0.0, 1.0, 1.0, 1.0, 1.0],
                expressiveSpatial: appearanceData.anim?.curve?.expressiveSpatial ?? [0.3, 0.0, 0.0, 1.0, 1.0, 1.0],
                colorFade: appearanceData.anim?.curve?.colorFade ?? [0.25, 0.1, 0.25, 1.0, 1.0, 1.0]
            },
            easing: {
                standard: _easing(appearanceData.anim?.easing?.standard ?? "OutCubic"),
                emphasized: _easing(appearanceData.anim?.easing?.emphasized ?? "OutCubic"),
                sharp: _easing(appearanceData.anim?.easing?.sharp ?? "InOutQuad"),
                smooth: _easing(appearanceData.anim?.easing?.smooth ?? "InOutCubic"),
                spring: _easing(appearanceData.anim?.easing?.spring ?? "OutBack"),
                linear: _easing(appearanceData.anim?.easing?.linear ?? "Linear"),
                quad: _easing(appearanceData.anim?.easing?.quad ?? "OutQuad"),
                inQuad: _easing(appearanceData.anim?.easing?.inQuad ?? "InQuad"),
                inCubic: _easing(appearanceData.anim?.easing?.inCubic ?? "InCubic"),
                outCubic: _easing(appearanceData.anim?.easing?.outCubic ?? "OutCubic"),
                inOutSine: _easing(appearanceData.anim?.easing?.inOutSine ?? "InOutSine"),
                outBack: _easing(appearanceData.anim?.easing?.outBack ?? "OutBack"),
                exit: _easing(appearanceData.anim?.easing?.exit ?? "InCubic"),
                fade: _easing(appearanceData.anim?.easing?.fade ?? "InOutSine")
            },
            scale: {
                pressed: appearanceData.anim?.scale?.pressed ?? 0.96,
                hover: appearanceData.anim?.scale?.hover ?? 1.02,
                bouncePeak: appearanceData.anim?.scale?.bouncePeak ?? 1.08,
                popupOpen: appearanceData.anim?.scale?.popupOpen ?? 0.86,
                full: appearanceData.anim?.scale?.full ?? 1.0
            }
        })

    readonly property var palette: ({
            white: appearanceData.colors?.white ?? "#ffffff",
            lightText: appearanceData.colors?.lightText ?? "#e6e6e6",
            cream: appearanceData.colors?.cream ?? "#f1ebe0",
            accent: appearanceData.colors?.accent ?? "#6b4f8a",
            success: appearanceData.colors?.success ?? "#a6e3a1",
            background: appearanceData.colors?.background ?? "#0d0c10"
        })

    // Convenience alias matching old API
    readonly property var appearance: ({
            fontFamily: fontFamily,
            materialIconFont: materialIconFont,
            opacity: opacity
        })

    // ============================================================
    //  PATHS
    // ============================================================

    readonly property var paths: ({
            recordingsDir: _expandHome(pathsData.recordingsDir ?? "~/Videos/wf-recorder"),
            profileImage: _expandHome(pathsData.profileImage ?? "~/.config/quickshell/assets/profile/profile.png"),
            keybindsConfig: pathsData.keybindsConfig ?? "/etc/nixos/home/hyprland/config/keybinds.lua",
            backlightRoot: pathsData.backlightRoot ?? "/sys/class/backlight",
            monitorBacklights: pathsData.monitorBacklights ?? ({}),
            clipboardCacheDir: pathsData.clipboardCacheDir ?? "/tmp/quickshell-clipboard",
            musicDir: _expandHome(pathsData.musicDir ?? "~/Music"),
            wifiQrCacheFile: pathsData.wifiQrCacheFile ?? "/tmp/quickshell-wifi-qr.png",
            notifDefaultSound: _expandHome(pathsData.notifDefaultSound ?? "~/.config/quickshell/assets/notifs/default.mp3"),
            notifInternetOnSound: _expandHome(pathsData.notifInternetOnSound ?? "~/.config/quickshell/assets/notifs/internet-on.oga"),
            notifInternetOffSound: _expandHome(pathsData.notifInternetOffSound ?? "~/.config/quickshell/assets/notifs/internet-off.oga"),
            wallpapersDir: _expandHome(pathsData.wallpapersDir ?? "~/Pictures/wallpapers")
        })

    // ============================================================
    //  BAR
    // ============================================================

    readonly property var bar: ({
            height: barData.height ?? 36,
            padding: barData.padding ?? 4,
            workspaces: {
                animationDuration: barData.workspaces?.animationDuration ?? 120,
                workspaceSize: barData.workspaces?.workspaceSize ?? 18,
                spacing: barData.workspaces?.spacing ?? 6,
                indicatorSize: barData.workspaces?.indicatorSize ?? 4,
                fontFamily: barData.workspaces?.fontFamily ?? "JetBrainsMono Nerd Font",
                fontPixelSize: barData.workspaces?.fontPixelSize ?? 11,
                emptyFontPixelSize: barData.workspaces?.emptyFontPixelSize ?? 11,
                hoverScale: barData.workspaces?.hoverScale ?? 1.1,
                pressScale: barData.workspaces?.pressScale ?? 0.95,
                indicatorMargin: barData.workspaces?.indicatorMargin ?? -2,
                pillMargin: barData.workspaces?.pillMargin ?? -5
            },
            islands: {
                spacing: barData.islands?.spacing ?? 6,
                leftHeight: barData.islands?.leftHeight ?? 26,
                leftRadius: barData.islands?.leftRadius ?? 16,
                leftPaddingH: barData.islands?.leftPaddingH ?? 12,
                leftContentSpacing: barData.islands?.leftContentSpacing ?? 10,
                centerHeight: barData.islands?.centerHeight ?? 26,
                centerRadius: barData.islands?.centerRadius ?? 16,
                centerPaddingH: barData.islands?.centerPaddingH ?? 14,
                rightHeight: barData.islands?.rightHeight ?? 26,
                rightRadius: barData.islands?.rightRadius ?? 16,
                rightPillPadding: barData.islands?.rightPillPadding ?? 12,
                pillInnerSpacing: barData.islands?.pillInnerSpacing ?? 4,
                pillDividerWidth: barData.islands?.pillDividerWidth ?? 1,
                pillDividerHeight: barData.islands?.pillDividerHeight ?? 10,
                pillDividerHeightTall: barData.islands?.pillDividerHeightTall ?? 12,
                pillDividerRadius: barData.islands?.pillDividerRadius ?? 0.5,
                audioSpacing: barData.islands?.audioSpacing ?? 6,
                powerSpacing: barData.islands?.powerSpacing ?? 6,
                connectivitySpacing: barData.islands?.connectivitySpacing ?? 4,
                mediaHeight: barData.islands?.mediaHeight ?? 26,
                mediaRadius: barData.islands?.mediaRadius ?? 16,
                mediaPaddingH: barData.islands?.mediaPaddingH ?? 12,
                mediaMarginLeft: barData.islands?.mediaMarginLeft ?? 8,
                borderWidth: barData.islands?.borderWidth ?? 0,
                elevation: barData.islands?.elevation ?? 3,
                centerElevation: barData.islands?.centerElevation ?? 4
            },
            indicators: {
                iconSize: barData.indicators?.iconSize ?? 14,
                audioIconSize: barData.indicators?.audioIconSize ?? 16,
                micIconSize: barData.indicators?.micIconSize ?? 16,
                valueSize: barData.indicators?.valueSize ?? 10,
                smallValueSize: barData.indicators?.smallValueSize ?? 11,
                pillSize: barData.indicators?.pillSize ?? 12,
                iconHeight: barData.indicators?.iconHeight ?? 20,
                tightSpacing: barData.indicators?.tightSpacing ?? 3,
                trayBoxSize: barData.indicators?.trayBoxSize ?? 24,
                trayIconSize: barData.indicators?.trayIconSize ?? 16,
                separatorHeight: barData.indicators?.separatorHeight ?? 12,
                workspaceSpacing: barData.indicators?.workspaceSpacing ?? 3,
                languageWidth: barData.indicators?.languageWidth ?? 32,
                languageHeight: barData.indicators?.languageHeight ?? 26
            },
            clock: {
                spacing: barData.clock?.spacing ?? 8,
                timeSpacing: barData.clock?.timeSpacing ?? 1,
                fontPixelSize: barData.clock?.fontPixelSize ?? 12,
                datePixelSize: barData.clock?.datePixelSize ?? 10,
                fontFamily: barData.clock?.fontFamily ?? "Inter",
                letterSpacing: barData.clock?.letterSpacing ?? 0.3,
                dateOpacity: barData.clock?.dateOpacity ?? 0.6,
                colonDimOpacity: barData.clock?.colonDimOpacity ?? 0.4,
                colonBlinkInterval: barData.clock?.colonBlinkInterval ?? 1000,
                hitMargin: barData.clock?.hitMargin ?? -6
            },
            battery: ({
                    cornerRadius: barData.battery?.cornerRadius ?? 4,
                    capsuleRadius: barData.battery?.capsuleRadius ?? 2,
                    pillRadius: barData.battery?.pillRadius ?? 5,
                    minPillWidth: barData.battery?.minPillWidth ?? 45,
                    pillHeight: barData.battery?.pillHeight ?? 16,
                    chargingPulseDuration: barData.battery?.chargingPulseDuration ?? 2000,
                    expandTimeoutMs: barData.battery?.expandTimeoutMs ?? 4000,
                    plugIconSize: barData.battery?.plugIconSize ?? 10,
                    lowPulseDuration: barData.battery?.lowPulseDuration ?? 1500,
                    barHeight: barData.battery?.barHeight ?? 24,
                    bodyWidth: barData.battery?.bodyWidth ?? 22,
                    bodyHeight: barData.battery?.bodyHeight ?? 14,
                    fillWidth: barData.battery?.fillWidth ?? 20,
                    fillHeight: barData.battery?.fillHeight ?? 12,
                    outlineWidth: barData.battery?.outlineWidth ?? 1.5,
                    boltWidth: barData.battery?.boltWidth ?? 3,
                    boltHeight: barData.battery?.boltHeight ?? 5,
                    boltRadius: barData.battery?.boltRadius ?? 1.5,
                    liquidLighten: barData.battery?.liquidLighten ?? 1.2,
                    fillMargin: barData.battery?.fillMargin ?? 2.5,
                    plugMargin: barData.battery?.plugMargin ?? -1,
                    boltMargin: barData.battery?.boltMargin ?? 2
                }),
            mediaPlayer: ({
                    noMediaSpacing: barData.mediaPlayer?.noMediaSpacing ?? 5,
                    dotSize: barData.mediaPlayer?.dotSize ?? 5,
                    artSize: barData.mediaPlayer?.artSize ?? 20,
                    artRadius: barData.mediaPlayer?.artRadius ?? 4,
                    controlButtonSpacing: barData.mediaPlayer?.controlButtonSpacing ?? 2,
                    emptyWidth: barData.mediaPlayer?.emptyWidth ?? 70,
                    emptyHeight: barData.mediaPlayer?.emptyHeight ?? 22,
                    controlIconSize: barData.mediaPlayer?.controlIconSize ?? 16,
                    controlIconRadius: barData.mediaPlayer?.controlIconRadius ?? 8,
                    visualizerMaxWidth: barData.mediaPlayer?.visualizerMaxWidth ?? 10,
                    visualizerStep: barData.mediaPlayer?.visualizerStep ?? 3,
                    visualizerDotSize: barData.mediaPlayer?.visualizerDotSize ?? 2,
                    visualizerDotRadius: barData.mediaPlayer?.visualizerDotRadius ?? 1,
                    controlAreaWidth: barData.mediaPlayer?.controlAreaWidth ?? 80,
                    separatorHeight: barData.mediaPlayer?.separatorHeight ?? 12,
                    progressWidth: barData.mediaPlayer?.progressWidth ?? 35,
                    progressHeight: barData.mediaPlayer?.progressHeight ?? 4,
                    progressRadius: barData.mediaPlayer?.progressRadius ?? 2,
                    handleSize: barData.mediaPlayer?.handleSize ?? 6,
                    handleRadius: barData.mediaPlayer?.handleRadius ?? 3,
                    playHoverLighten: barData.mediaPlayer?.playHoverLighten ?? 1.08
                }),
            popup: ({
                    contentSpacing: barData.popup?.contentSpacing ?? 8,
                    closeTimerInterval: barData.popup?.closeTimerInterval ?? 400,
                    hostTopMargin: barData.popup?.hostTopMargin ?? 4,
                    hostPadding: barData.popup?.hostPadding ?? 12,
                    contentOffsetY: barData.popup?.contentOffsetY ?? 4,
                    networkWidth: barData.popup?.networkWidth ?? uiData.panel?.networkWidth ?? 340,
                    kdeconnectWidth: barData.popup?.kdeconnectWidth ?? 340,
                    defaultWidth: barData.popup?.defaultWidth ?? 320,
                    openAnimationDuration: barData.popup?.openAnimationDuration ?? 280,
                    scaleCloseDuration: barData.popup?.scaleCloseDuration ?? 250,
                    opacityCloseDuration: barData.popup?.opacityCloseDuration ?? 220,
                    closePauseDuration: barData.popup?.closePauseDuration ?? 250
                }),
            networkPanel: ({
                    listPadding: barData.networkPanel?.listPadding ?? 4,
                    listMaxHeight: barData.networkPanel?.listMaxHeight ?? 280,
                    listExtra: barData.networkPanel?.listExtra ?? 8,
                    emptyStateHeight: barData.networkPanel?.emptyStateHeight ?? 96,
                    actionScale: barData.networkPanel?.actionScale ?? 0.9,
                    actionMargin: barData.networkPanel?.actionMargin ?? 20,
                    rowMargin: barData.networkPanel?.rowMargin ?? 10,
                    qrButtonSize: barData.networkPanel?.qrButtonSize ?? 18,
                    qrImageSize: barData.networkPanel?.qrImageSize ?? 220,
                    qrModuleSize: barData.networkPanel?.qrModuleSize ?? 6,
                    qrTitleSize: barData.networkPanel?.qrTitleSize ?? 13,
                    qrHintSize: barData.networkPanel?.qrHintSize ?? 11,
                    qrDialogPadding: barData.networkPanel?.qrDialogPadding ?? 16
                }),
            bluetoothPanel: ({
                    listPadding: barData.bluetoothPanel?.listPadding ?? 4,
                    listMaxHeight: barData.bluetoothPanel?.listMaxHeight ?? 260,
                    listExtra: barData.bluetoothPanel?.listExtra ?? 8,
                    emptyStateHeight: barData.bluetoothPanel?.emptyStateHeight ?? 96
                }),
            kdeconnectPanel: ({
                    cardPadding: barData.kdeconnectPanel?.cardPadding ?? 12,
                    deviceIconBox: barData.kdeconnectPanel?.deviceIconBox ?? 48,
                    deviceIconSize: barData.kdeconnectPanel?.deviceIconSize ?? 22,
                    chipHeight: barData.kdeconnectPanel?.chipHeight ?? 30,
                    actionHeight: barData.kdeconnectPanel?.actionHeight ?? 40,
                    batteryBarHeight: barData.kdeconnectPanel?.batteryBarHeight ?? 6,
                    statIconSize: barData.kdeconnectPanel?.statIconSize ?? 15,
                    statTextSize: barData.kdeconnectPanel?.statTextSize ?? 12,
                    lowBatteryPercent: barData.kdeconnectPanel?.lowBatteryPercent ?? 15,
                    nearbyMaxHeight: barData.kdeconnectPanel?.nearbyMaxHeight ?? 112,
                    emptyStateHeight: barData.kdeconnectPanel?.emptyStateHeight ?? 112,
                    confirmMs: barData.kdeconnectPanel?.confirmMs ?? 2600,
                    badgeSize: barData.kdeconnectPanel?.badgeSize ?? 6
                }),
            layout: ({
                    containerMarginH: barData.layout?.containerMarginH ?? 11,
                    containerMarginTop: barData.layout?.containerMarginTop ?? 3,
                    containerHeightOffset: barData.layout?.containerHeightOffset ?? 6
                })
        })

    // ============================================================
    //  UI
    // ============================================================

    readonly property var ui: ({
            popup: {
                backgroundOpacity: uiData.popup?.backgroundOpacity ?? opacity,
                searchFieldOpacity: uiData.popup?.searchFieldOpacity ?? 0.55,
                cornerRadius: uiData.popup?.cornerRadius ?? 24,
                contentMargin: uiData.popup?.contentMargin ?? 18,
                contentSpacing: uiData.popup?.contentSpacing ?? 14,
                borderWidth: uiData.popup?.borderWidth ?? 1,
                searchHeight: uiData.popup?.searchHeight ?? 58,
                searchRadius: uiData.popup?.searchRadius ?? 18,
                listSpacing: uiData.popup?.listSpacing ?? 6,
                listHighlightMoveDuration: uiData.popup?.listHighlightMoveDuration ?? 170,
                listHighlightRadius: uiData.popup?.listHighlightRadius ?? 18,
                listIndicatorHeight: uiData.popup?.listIndicatorHeight ?? 26,
                listIndicatorRadius: uiData.popup?.listIndicatorRadius ?? 1.5,
                listIndicatorMargin: uiData.popup?.listIndicatorMargin ?? 24,
                itemHeight: uiData.popup?.itemHeight ?? 64,
                itemMarginH: uiData.popup?.itemMarginH ?? 14,
                itemMarginV: uiData.popup?.itemMarginV ?? 10,
                itemSpacing: uiData.popup?.itemSpacing ?? 14,
                itemIconBox: uiData.popup?.itemIconBox ?? 44,
                itemIconRadius: uiData.popup?.itemIconRadius ?? 15,
                itemIconImageSize: uiData.popup?.itemIconImageSize ?? 28,
                itemTitleSize: uiData.popup?.itemTitleSize ?? 15,
                itemSubtitleSize: uiData.popup?.itemSubtitleSize ?? 12,
                itemSubtitleSpacing: uiData.popup?.itemSubtitleSpacing ?? 2,
                itemTrailingIconSize: uiData.popup?.itemTrailingIconSize ?? 18,
                searchIconSize: uiData.popup?.searchIconSize ?? 18,
                searchFocusRingMargin: uiData.popup?.searchFocusRingMargin ?? -3,
                searchFocusRingWidth: uiData.popup?.searchFocusRingWidth ?? 3,
                searchIconBox: uiData.popup?.searchIconBox ?? 38,
                searchIconBoxRadius: uiData.popup?.searchIconBoxRadius ?? 19,
                searchInputFontSize: uiData.popup?.searchInputFontSize ?? 15,
                searchCountFontSize: uiData.popup?.searchCountFontSize ?? 12,
                buttonHeight: uiData.popup?.buttonHeight ?? 58,
                buttonRadius: uiData.popup?.buttonRadius ?? 18,
                buttonIconBox: uiData.popup?.buttonIconBox ?? 38,
                buttonIconBoxRadius: uiData.popup?.buttonIconBoxRadius ?? 19,
                buttonIconSize: uiData.popup?.buttonIconSize ?? 19,
                buttonLabelSize: uiData.popup?.buttonLabelSize ?? 14,
                contentSeparatorHeight: uiData.popup?.contentSeparatorHeight ?? 1,
                contentInnerSpacing: uiData.popup?.contentInnerSpacing ?? 12,
                animationDuration: uiData.popup?.animationDuration ?? 170,
                scaleDuration: uiData.popup?.scaleDuration ?? 240,
                slideDuration: uiData.popup?.slideDuration ?? 260,
                scrollBarWidth: uiData.popup?.scrollBarWidth ?? 4,
                scrollBarRadius: uiData.popup?.scrollBarRadius ?? 2,
                listIndicatorWidth: uiData.popup?.listIndicatorWidth ?? 6,
                listIndicatorInactiveWidth: uiData.popup?.listIndicatorInactiveWidth ?? 4,
                itemFallbackWidth: uiData.popup?.itemFallbackWidth ?? 300,
                searchLeftMargin: uiData.popup?.searchLeftMargin ?? 10,
                searchRightMargin: uiData.popup?.searchRightMargin ?? 12,
                buttonLeftMargin: uiData.popup?.buttonLeftMargin ?? 10,
                buttonRightMargin: uiData.popup?.buttonRightMargin ?? 14,
                flickableRightMargin: uiData.popup?.flickableRightMargin ?? 2,
                listItemX: uiData.popup?.listItemX ?? 5,
                scrollbarHitInset: uiData.popup?.scrollbarHitInset ?? -4
            },
            osd: {
                defaultTimeoutMs: modulesData.osd?.defaultTimeoutMs ?? 2000,
                volumeTimeoutMs: modulesData.osd?.volumeTimeoutMs ?? modulesData.osd?.defaultTimeoutMs ?? 2000,
                brightnessTimeoutMs: modulesData.osd?.brightnessTimeoutMs ?? modulesData.osd?.defaultTimeoutMs ?? 2000,
                micTimeoutMs: modulesData.osd?.micTimeoutMs ?? modulesData.osd?.defaultTimeoutMs ?? 2000,
                keyboardTimeoutMs: modulesData.osd?.keyboardTimeoutMs ?? modulesData.osd?.defaultTimeoutMs ?? 2000,
                playerctlTimeoutMs: modulesData.osd?.playerctlTimeoutMs ?? modulesData.osd?.defaultTimeoutMs ?? 2000,
                translatorTimeoutMs: modulesData.osd?.translatorTimeoutMs ?? modulesData.osd?.defaultTimeoutMs ?? 2000,
                screenRecorderTimeoutMs: modulesData.osd?.screenRecorderTimeoutMs ?? modulesData.osd?.defaultTimeoutMs ?? 2000,
                opacity: uiData.osd?.opacity ?? 1.0,
                metaSpacing: uiData.osd?.metaSpacing ?? 3,
                tightSpacing: uiData.osd?.tightSpacing ?? 2,
                keyboard: {
                    iconSize: uiData.osd?.keyboard?.iconSize ?? 30,
                    titleSize: uiData.osd?.keyboard?.titleSize ?? 16
                },
                width: uiData.osd?.width ?? 286,
                height: uiData.osd?.height ?? 60,
                tallHeight: uiData.osd?.tallHeight ?? 80,
                marginTop: uiData.osd?.marginTop ?? 20,
                marginRight: uiData.osd?.marginRight ?? 12,
                padding: uiData.osd?.padding ?? 16,
                cornerRadius: uiData.osd?.cornerRadius ?? 24,
                iconSize: uiData.osd?.iconSize ?? 28,
                titleSize: uiData.osd?.titleSize ?? 14,
                bodySize: uiData.osd?.bodySize ?? 12,
                spacing: uiData.osd?.spacing ?? 12,
                hideScale: uiData.osd?.hideScale ?? 0.95,
                animationDuration: uiData.osd?.animationDuration ?? 280,
                shadowBlur: uiData.osd?.shadowBlur ?? 0.35,
                shadowScale: uiData.osd?.shadowScale ?? 1.0,
                shadowVerticalOffset: uiData.osd?.shadowVerticalOffset ?? 4,
                valueLabelWidth: uiData.osd?.valueLabelWidth ?? 38,
                sliderHeight: uiData.osd?.sliderHeight ?? 10,
                sliderRadius: uiData.osd?.sliderRadius ?? 5,
                sliderDotSize: uiData.osd?.sliderDotSize ?? 5,
                sliderDotRadius: uiData.osd?.sliderDotRadius ?? 3,
                sliderActiveBorderWidth: uiData.osd?.sliderActiveBorderWidth ?? 2,
                volumeMax: uiData.osd?.volumeMax ?? 150,
                brightnessMax: uiData.osd?.brightnessMax ?? 100,
                iconInset: uiData.osd?.iconInset ?? -4
            },
            window: {
                margin: uiData.window?.margin ?? 12,
                omniboxWidth: uiData.window?.omniboxWidth ?? 500,
                keybindsHeight: uiData.window?.keybindsHeight ?? 600
            },
            panel: {
                networkWidth: uiData.panel?.networkWidth ?? 340,
                networkImplicitHeight: uiData.panel?.networkImplicitHeight ?? 400,
                bluetoothImplicitHeight: uiData.panel?.bluetoothImplicitHeight ?? 400,
                kdeconnectImplicitHeight: uiData.panel?.kdeconnectImplicitHeight ?? 400,
                cornerRadius: uiData.panel?.cornerRadius ?? 24,
                padding: uiData.panel?.padding ?? 16,
                spacing: uiData.panel?.spacing ?? 12,
                headerIconSize: uiData.panel?.headerIconSize ?? 20,
                headerTitleSize: uiData.panel?.headerTitleSize ?? 14,
                headerCloseSize: uiData.panel?.headerCloseSize ?? 32,
                itemRadius: uiData.panel?.itemRadius ?? 12,
                itemPadding: uiData.panel?.itemPadding ?? 12,
                itemIconBox: uiData.panel?.itemIconBox ?? 38,
                itemIconSize: uiData.panel?.itemIconSize ?? 18,
                itemTitleSize: uiData.panel?.itemTitleSize ?? 14,
                itemSubtitleSize: uiData.panel?.itemSubtitleSize ?? 11,
                toggleWidth: uiData.panel?.toggleWidth ?? 44,
                toggleHeight: uiData.panel?.toggleHeight ?? 24,
                toggleRadius: uiData.panel?.toggleRadius ?? 12,
                toggleKnobSize: uiData.panel?.toggleKnobSize ?? 18,
                toggleKnobRadius: uiData.panel?.toggleKnobRadius ?? 9,
                emptyIconSize: uiData.panel?.emptyIconSize ?? 36,
                emptySubtitleSize: uiData.panel?.emptySubtitleSize ?? 11,
                actionButtonHeight: uiData.panel?.actionButtonHeight ?? 36,
                actionButtonFontSize: uiData.panel?.actionButtonFontSize ?? 12,
                listSpacing: uiData.panel?.listSpacing ?? 4,
                headerIconBox: uiData.panel?.headerIconBox ?? 36,
                microSpacing: uiData.panel?.microSpacing ?? 2,
                itemActionHeight: uiData.panel?.itemActionHeight ?? 52,
                contentSpacing: uiData.panel?.contentSpacing ?? 10,
                listGap: uiData.panel?.listGap ?? 4,
                actionIconSize: uiData.panel?.actionIconSize ?? 28,
                actionIconRadius: uiData.panel?.actionIconRadius ?? 14,
                dialogWidth: uiData.panel?.dialogWidth ?? 300,
                dialogPaddingVertical: uiData.panel?.dialogPaddingVertical ?? 40,
                dialogSpacing: uiData.panel?.dialogSpacing ?? 14,
                dialogFieldHeight: uiData.panel?.dialogFieldHeight ?? 40,
                dialogLabelWidth: uiData.panel?.dialogLabelWidth ?? 70,
                dialogButtonWidth: uiData.panel?.dialogButtonWidth ?? 80
            },
            controlCenter: {
                width: uiData.controlCenter?.width ?? 440,
                maxHeight: uiData.controlCenter?.maxHeight ?? 860,
                padding: uiData.controlCenter?.padding ?? 16,
                spacing: uiData.controlCenter?.spacing ?? 12,
                margin: uiData.controlCenter?.margin ?? 12,
                cornerRadius: uiData.controlCenter?.cornerRadius ?? 24,
                widgetSpacing: uiData.controlCenter?.widgetSpacing ?? 16,
                headerTimeSize: uiData.controlCenter?.headerTimeSize ?? 18,
                headerDateSize: uiData.controlCenter?.headerDateSize ?? 11,
                toggleSize: uiData.controlCenter?.toggleSize ?? 48,
                toggleRadius: uiData.controlCenter?.toggleRadius ?? 14,
                toggleIconSize: uiData.controlCenter?.toggleIconSize ?? 20,
                sectionRadius: uiData.controlCenter?.sectionRadius ?? 20,
                cardRadius: uiData.controlCenter?.cardRadius ?? 20,
                cardRadiusOffset: uiData.controlCenter?.cardRadiusOffset ?? 8,
                cardRadiusOffsetMedium: uiData.controlCenter?.cardRadiusOffsetMedium ?? 4,
                contentMarginExtra: uiData.controlCenter?.contentMarginExtra ?? 8,
                contentSpacingExtra: uiData.controlCenter?.contentSpacingExtra ?? 12,
                headerCardHeight: uiData.controlCenter?.headerCardHeight ?? 84,
                headerAvatarLarge: uiData.controlCenter?.headerAvatarLarge ?? 60,
                headerAvatarLargeRadius: uiData.controlCenter?.headerAvatarLargeRadius ?? 30,
                headerSubNameSize: uiData.controlCenter?.headerSubNameSize ?? 16,
                headerDateExtra: uiData.controlCenter?.headerDateExtra ?? 1,
                sleepButtonSize: uiData.controlCenter?.sleepButtonSize ?? 26,
                sleepButtonRadius: uiData.controlCenter?.sleepButtonRadius ?? 13,
                sleepButtonIconSize: uiData.controlCenter?.sleepButtonIconSize ?? 18,
                sleepButtonIconHorizontalOffset: uiData.controlCenter?.sleepButtonIconHorizontalOffset ?? 1,
                sectionDividerHeight: uiData.controlCenter?.sectionDividerHeight ?? 4,
                statsHeight: uiData.controlCenter?.statsHeight ?? 82,
                statsDividerHeight: uiData.controlCenter?.statsDividerHeight ?? 36,
                statsTrackHeight: uiData.controlCenter?.statsTrackHeight ?? 4,
                statsTrackRadius: uiData.controlCenter?.statsTrackRadius ?? 2,
                statsSpacing: uiData.controlCenter?.statsSpacing ?? 2,
                statsIconSize: uiData.controlCenter?.statsIconSize ?? 40,
                mediaCardRadiusOffset: uiData.controlCenter?.mediaCardRadiusOffset ?? 2,
                mediaArtSize: uiData.controlCenter?.mediaArtSize ?? 56,
                mediaArtTitleSize: uiData.controlCenter?.mediaArtTitleSize ?? 28,
                mediaControlSpacing: uiData.controlCenter?.mediaControlSpacing ?? 10,
                mediaSubSize: uiData.controlCenter?.mediaSubSize ?? 14,
                mediaButtonSmall: uiData.controlCenter?.mediaButtonSmall ?? 30,
                mediaButtonLarge: uiData.controlCenter?.mediaButtonLarge ?? 40,
                mediaButtonSmallRadius: uiData.controlCenter?.mediaButtonSmallRadius ?? 15,
                mediaButtonLargeRadius: uiData.controlCenter?.mediaButtonLargeRadius ?? 20,
                mediaListItemHeight: uiData.controlCenter?.mediaListItemHeight ?? 40,
                mediaRowHeight: uiData.controlCenter?.mediaRowHeight ?? 28,
                toggleCardHeight: uiData.controlCenter?.toggleCardHeight ?? 80,
                toggleIconExtra: uiData.controlCenter?.toggleIconExtra ?? 6,
                toggleStatusSize: uiData.controlCenter?.toggleStatusSize ?? 15,
                menuSpacing: uiData.controlCenter?.menuSpacing ?? 14,
                menuOptionHeight: uiData.controlCenter?.menuOptionHeight ?? 42,
                menuSelectorSize: uiData.controlCenter?.menuSelectorSize ?? 48,
                menuSelectorActiveRadius: uiData.controlCenter?.menuSelectorActiveRadius ?? 14,
                menuSelectorIconSize: uiData.controlCenter?.menuSelectorIconSize ?? 26,
                menuSelectorTitleSize: uiData.controlCenter?.menuSelectorTitleSize ?? 15,
                menuSelectorSubtitleSize: uiData.controlCenter?.menuSelectorSubtitleSize ?? 12,
                menuSelectorChevronSize: uiData.controlCenter?.menuSelectorChevronSize ?? 18,
                menuSelectorSpacing: uiData.controlCenter?.menuSelectorSpacing ?? 12,
                menuSelectorTextSpacing: uiData.controlCenter?.menuSelectorTextSpacing ?? 2,
                menuSelectorHeight: uiData.controlCenter?.menuSelectorHeight ?? 80,
                menuExpandedHeight: uiData.controlCenter?.menuExpandedHeight ?? 220,
                menuOptionIconSize: uiData.controlCenter?.menuOptionIconSize ?? 18,
                menuOptionTextSize: uiData.controlCenter?.menuOptionTextSize ?? 14,
                menuOptionSpacing: uiData.controlCenter?.menuOptionSpacing ?? 10,
                clearButtonWidthExtra: uiData.controlCenter?.clearButtonWidthExtra ?? 24,
                clearButtonHeight: uiData.controlCenter?.clearButtonHeight ?? 32,
                clearButtonRadius: uiData.controlCenter?.clearButtonRadius ?? 16,
                notificationCardPadding: uiData.controlCenter?.notificationCardPadding ?? 24,
                notificationEmptySize: uiData.controlCenter?.notificationEmptySize ?? 90,
                notificationMaxHeight: uiData.controlCenter?.notificationMaxHeight ?? 300,
                hideScale: uiData.controlCenter?.hideScale ?? 0.95,
                animationDuration: uiData.controlCenter?.animationDuration ?? 280,
                menuMarginH: uiData.controlCenter?.menuMarginH ?? 20,
                menuMarginV: uiData.controlCenter?.menuMarginV ?? 16,
                menuRowMarginH: uiData.controlCenter?.menuRowMarginH ?? 14,
                toggleMarginH: uiData.controlCenter?.toggleMarginH ?? 20,
                notificationItemMargin: uiData.controlCenter?.notificationItemMargin ?? 14,
                mediaCardMargin: uiData.controlCenter?.mediaCardMargin ?? 10,
                profileQuote: uiData.controlCenter?.profileQuote ?? "Suicidal Thoughts...",
                profileName: uiData.controlCenter?.profileName ?? "Genocide"
            }
        })

    // Legacy alias (compat with old consumers)
    readonly property var controlCenter: ui.controlCenter

    // ============================================================
    //  NOTIFICATIONS
    // ============================================================

    readonly property var notifications: ({
            opacity: notificationsData.opacity ?? 1.0,
            popupWidth: notificationsData.popupWidth ?? 340,
            popupWindowHeight: notificationsData.popupWindowHeight ?? 800,
            timeoutMs: notificationsData.timeoutMs ?? 7000,
            spacing: notificationsData.spacing ?? 8,
            margin: notificationsData.margin ?? 8,
            cornerRadius: notificationsData.cornerRadius ?? 18,
            padding: notificationsData.padding ?? 16,
            iconSize: notificationsData.iconSize ?? 36,
            glyphContainerSize: notificationsData.glyphContainerSize ?? 38,
            glyphSize: notificationsData.glyphSize ?? 30,
            internetIcons: ({
                    iconTokenPrefix: notificationsData.internetIcons?.iconTokenPrefix ?? "",
                    off: notificationsData.internetIcons?.off ?? "",
                    bad: notificationsData.internetIcons?.bad ?? "",
                    good: notificationsData.internetIcons?.good ?? ""
                }),
            appNameSize: notificationsData.appNameSize ?? 11,
            historyTimestampSize: notificationsData.historyTimestampSize ?? 12,
            historyTime24Hour: notificationsData.historyTime24Hour ?? false,
            titleSize: notificationsData.titleSize ?? 14,
            cardSpacing: notificationsData.cardSpacing ?? 2,
            dragRotation: notificationsData.dragRotation ?? 0.015,
            swipeOpacityCap: notificationsData.swipeOpacityCap ?? 0.85,
            swipeOpacityFactor: notificationsData.swipeOpacityFactor ?? 1.5,
            appNameBottomMargin: notificationsData.appNameBottomMargin ?? 7,
            bodySize: notificationsData.bodySize ?? 12,
            actionHeight: notificationsData.actionHeight ?? 28,
            actionRadius: notificationsData.actionRadius ?? 14,
            actionFontSize: notificationsData.actionFontSize ?? 11,
            swipeThreshold: notificationsData.swipeThreshold ?? 0.35,
            entryAnimationDuration: notificationsData.entryAnimationDuration ?? 200,
            exitAnimationDuration: notificationsData.exitAnimationDuration ?? 160,
            progressHeight: notificationsData.progressHeight ?? 2,
            progressRadius: notificationsData.progressRadius ?? 1
        })

    // ============================================================
    //  MODULES
    // ============================================================

    readonly property var omnibox: ({
            enabled: modulesData.omnibox?.enabled ?? true,
            width: modulesData.omnibox?.width ?? 500,
            height: modulesData.omnibox?.height ?? 600,
            maxResults: modulesData.omnibox?.maxResults ?? 8,
            terminalCommand: modulesData.omnibox?.terminalCommand ?? ["foot"],
            browserCommand: modulesData.omnibox?.browserCommand ?? "xdg-open",
            terminalLauncherCommand: modulesData.omnibox?.terminalLauncherCommand ?? "kitty --single-instance",
            webSearchUrl: modulesData.omnibox?.webSearchUrl ?? "https://www.google.com/search?q={}",
            itemHeight: modulesData.omnibox?.itemHeight ?? 60,
            itemRadius: modulesData.omnibox?.itemRadius ?? 16,
            itemIconSize: modulesData.omnibox?.itemIconSize ?? 38,
            itemIconRadius: modulesData.omnibox?.itemIconRadius ?? 10,
            itemTitleSize: modulesData.omnibox?.itemTitleSize ?? 15,
            itemSubtitleSize: modulesData.omnibox?.itemSubtitleSize ?? 12,
            itemSpacing: modulesData.omnibox?.itemSpacing ?? 12,
            padding: modulesData.omnibox?.padding ?? 12,
            emptyMessageSize: modulesData.omnibox?.emptyMessageSize ?? 18,
            microSpacing: modulesData.omnibox?.microSpacing ?? 2,
            calculatorPrecision: modulesData.omnibox?.calculatorPrecision ?? 10,
            historyDayMs: modulesData.omnibox?.historyDayMs ?? 0,
            historyRecencyDays: modulesData.omnibox?.historyRecencyDays ?? 0,
            calcItemExtra: modulesData.omnibox?.calcItemExtra ?? 0,
            fileSearchMaxResults: modulesData.omnibox?.fileSearchMaxResults ?? 40,
            fileSearchDebounceMs: modulesData.omnibox?.fileSearchDebounceMs ?? 100,
            fileSearchExclude: modulesData.omnibox?.fileSearchExclude ?? "",
            fileSearchCommand: modulesData.omnibox?.fileSearchCommand ?? []
        })

    readonly property int defaultOsdTimeoutMs: modulesData.osd?.defaultTimeoutMs ?? 2000

    readonly property var osd: ({
            defaultTimeoutMs: root.defaultOsdTimeoutMs,
            volumeTimeoutMs: modulesData.osd?.volumeTimeoutMs ?? root.defaultOsdTimeoutMs,
            brightnessTimeoutMs: modulesData.osd?.brightnessTimeoutMs ?? root.defaultOsdTimeoutMs,
            micTimeoutMs: modulesData.osd?.micTimeoutMs ?? root.defaultOsdTimeoutMs,
            keyboardTimeoutMs: modulesData.osd?.keyboardTimeoutMs ?? root.defaultOsdTimeoutMs,
            playerctlTimeoutMs: modulesData.osd?.playerctlTimeoutMs ?? root.defaultOsdTimeoutMs,
            translatorTimeoutMs: modulesData.osd?.translatorTimeoutMs ?? root.defaultOsdTimeoutMs,
            screenRecorderTimeoutMs: modulesData.osd?.screenRecorderTimeoutMs ?? root.defaultOsdTimeoutMs
        })

    readonly property var clipboard: ({
            reloadDelayMs: modulesData.clipboard?.reloadDelayMs ?? 150,
            itemHeight: modulesData.clipboard?.itemHeight ?? 64,
            searchHeight: modulesData.clipboard?.searchHeight ?? 48,
            emptyMessageSize: modulesData.clipboard?.emptyMessageSize ?? 18,
            cardRadius: modulesData.clipboard?.cardRadius ?? 18,
            iconTileSize: modulesData.clipboard?.iconTileSize ?? 42,
            iconTileRadius: modulesData.clipboard?.iconTileRadius ?? 16,
            imageHeight: modulesData.clipboard?.imageHeight ?? 160,
            deleteAreaMargin: modulesData.clipboard?.deleteAreaMargin ?? 14,
            iconMargin: modulesData.clipboard?.iconMargin ?? 10
        })

    readonly property var calendar: ({
            anchorGap: modulesData.calendar?.anchorGap ?? 2,
            openScaleX: modulesData.calendar?.openScaleX ?? 0.42,
            openCollapsedHeight: modulesData.calendar?.openCollapsedHeight ?? 0,
            width: modulesData.calendar?.width ?? 340,
            columns: modulesData.calendar?.columns ?? 7,
            rows: modulesData.calendar?.rows ?? 6,
            cellSize: modulesData.calendar?.cellSize ?? 44,
            cellRadius: modulesData.calendar?.cellRadius ?? 20,
            headerHeight: modulesData.calendar?.headerHeight ?? 40,
            headerSize: modulesData.calendar?.headerSize ?? 15,
            weekdaySize: modulesData.calendar?.weekdaySize ?? 11,
            daySize: modulesData.calendar?.daySize ?? 13,
            navIconSize: modulesData.calendar?.navIconSize ?? 18,
            todayRingWidth: modulesData.calendar?.todayRingWidth ?? 1.5,
            footerHeight: modulesData.calendar?.footerHeight ?? 48,
            gridSpacing: modulesData.calendar?.gridSpacing ?? 4
        })

    readonly property var screenRecorder: ({
            copyToClipboard: modulesData.screenRecorder?.copyToClipboard ?? true
        })

    readonly property var audioMixer: ({
            rowHeight: modulesData.audioMixer?.rowHeight ?? 90,
            rowGap: modulesData.audioMixer?.rowGap ?? 10,
            headerHeight: modulesData.audioMixer?.headerHeight ?? 44,
            headerIconSize: modulesData.audioMixer?.headerIconSize ?? 40,
            headerGlyphSize: modulesData.audioMixer?.headerGlyphSize ?? 20,
            badgeHeight: modulesData.audioMixer?.badgeHeight ?? 30,
            badgeGlyphSize: modulesData.audioMixer?.badgeGlyphSize ?? 15,
            iconBoxSize: modulesData.audioMixer?.iconBoxSize ?? 48,
            iconSize: modulesData.audioMixer?.iconSize ?? 24,
            nameSize: modulesData.audioMixer?.nameSize ?? 14,
            subSize: modulesData.audioMixer?.subSize ?? 12,
            sliderHeight: modulesData.audioMixer?.sliderHeight ?? 8,
            sliderKnobSize: modulesData.audioMixer?.sliderKnobSize ?? 20,
            muteButtonSize: modulesData.audioMixer?.muteButtonSize ?? 38,
            muteIconSize: modulesData.audioMixer?.muteIconSize ?? 20,
            emptyHeight: modulesData.audioMixer?.emptyHeight ?? 168,
            emptyIconBoxSize: modulesData.audioMixer?.emptyIconBoxSize ?? 64,
            emptyIconSize: modulesData.audioMixer?.emptyIconSize ?? 28,
            emptyMessageSize: modulesData.audioMixer?.emptyMessageSize ?? 18,
            unityVolume: modulesData.audioMixer?.unityVolume ?? 100,
            snapTolerancePercent: modulesData.audioMixer?.snapTolerancePercent ?? 2,
            wheelStepPercent: modulesData.audioMixer?.wheelStepPercent ?? 5,
            volumeSendIntervalMs: modulesData.audioMixer?.volumeSendIntervalMs ?? 70,
            settleDelayMs: modulesData.audioMixer?.settleDelayMs ?? 600
        })

    readonly property var translator: ({
            opacity: modulesData.translator?.opacity ?? 1.0
        })

    readonly property var kdeconnect: ({
            script: modulesData.kdeconnect?.script ?? `${root._cfgHome()}/quickshell/scripts/kdeconnect.sh`,
            feedbackMs: modulesData.kdeconnect?.feedbackMs ?? 2800
        })

    readonly property var emojies: ({
            maxRecent: modulesData.emojies?.maxRecent ?? 30,
            emptyMessageSize: modulesData.emojies?.emptyMessageSize ?? 18,
            cardRadius: modulesData.emojies?.cardRadius ?? 18,
            iconTileSize: modulesData.emojies?.iconTileSize ?? 42,
            iconTileRadius: modulesData.emojies?.iconTileRadius ?? 16,
            itemMargin: modulesData.emojies?.itemMargin ?? 10
        })

    readonly property var wallpaperSelector: ({
            thumbnailRadius: modulesData.wallpaperSelector?.thumbnailRadius ?? 12,
            spacing: modulesData.wallpaperSelector?.spacing ?? 12,
            searchHeight: modulesData.wallpaperSelector?.searchHeight ?? 48,
            fetchDelayMs: modulesData.wallpaperSelector?.fetchDelayMs ?? 80,
            settleDelayMs: modulesData.wallpaperSelector?.settleDelayMs ?? 320,
            previewTransitionMs: modulesData.wallpaperSelector?.previewTransitionMs ?? 380,
            carouselMoveDurationMs: modulesData.wallpaperSelector?.carouselMoveDurationMs ?? 320,
            searchBarHeight: modulesData.wallpaperSelector?.searchBarHeight ?? 58,
            searchSpacing: modulesData.wallpaperSelector?.searchSpacing ?? 14,
            headerSpacing: modulesData.wallpaperSelector?.headerSpacing ?? 16,
            filterSpacing: modulesData.wallpaperSelector?.filterSpacing ?? 12,
            swatchSize: modulesData.wallpaperSelector?.swatchSize ?? 30,
            optionWidth: modulesData.wallpaperSelector?.optionWidth ?? 128,
            optionHeight: modulesData.wallpaperSelector?.optionHeight ?? 52,
            optionIconSize: modulesData.wallpaperSelector?.optionIconSize ?? 26,
            searchBorderWidth: modulesData.wallpaperSelector?.searchBorderWidth ?? 1.5,
            optionBorderWidth: modulesData.wallpaperSelector?.optionBorderWidth ?? 2,
            optionOverlap: modulesData.wallpaperSelector?.optionOverlap ?? -8,
            previewHeaderY: modulesData.wallpaperSelector?.previewHeaderY ?? 56,
            previewInfoLeftMargin: modulesData.wallpaperSelector?.previewInfoLeftMargin ?? 84,
            previewInfoBottomMargin: modulesData.wallpaperSelector?.previewInfoBottomMargin ?? 30,
            previewBottomMargin: modulesData.wallpaperSelector?.previewBottomMargin ?? 54
        })

    readonly property var keybinds: ({
            width: modulesData.keybinds?.width ?? 1000,
            height: modulesData.keybinds?.height ?? 600,
            cellWidth: modulesData.keybinds?.cellWidth ?? 320,
            cellHeight: modulesData.keybinds?.cellHeight ?? 90,
            cardWidth: modulesData.keybinds?.cardWidth ?? 300,
            cardHeight: modulesData.keybinds?.cardHeight ?? 70,
            cardRadius: modulesData.keybinds?.cardRadius ?? 18,
            keyBoxWidth: modulesData.keybinds?.keyBoxWidth ?? 110,
            keyBoxHeight: modulesData.keybinds?.keyBoxHeight ?? 40,
            keyBoxRadius: modulesData.keybinds?.keyBoxRadius ?? 12,
            keyFontSize: modulesData.keybinds?.keyFontSize ?? 13,
            descFontSize: modulesData.keybinds?.descFontSize ?? 15,
            searchHeight: modulesData.keybinds?.searchHeight ?? 48
        })

    readonly property var systemd: ({
            listWidth: modulesData.systemd?.listWidth ?? 360,
            rowHeight: modulesData.systemd?.rowHeight ?? 52,
            logLines: modulesData.systemd?.logLines ?? 400,
            activityLines: modulesData.systemd?.activityLines ?? 4000,
            activitySince: modulesData.systemd?.activitySince ?? "-7d",
            defaultTimeMode: modulesData.systemd?.defaultTimeMode ?? "relative",
            clockFormat: modulesData.systemd?.clockFormat ?? "h:mm:ss AP",
            successColor: modulesData.systemd?.successColor ?? "#8bd49c",
            warningColor: modulesData.systemd?.warningColor ?? "#e5c07b"
        })

    readonly property var powermenu: ({
            buttonSize: modulesData.powermenu?.buttonSize ?? 120,
            buttonRadius: modulesData.powermenu?.buttonRadius ?? 24,
            buttonIconSize: modulesData.powermenu?.buttonIconSize ?? 36,
            buttonLabelSize: modulesData.powermenu?.buttonLabelSize ?? 13,
            buttonSpacing: modulesData.powermenu?.buttonSpacing ?? 16,
            opacity: modulesData.powermenu?.opacity ?? 0.82,
            overlayOpacity: modulesData.powermenu?.overlayOpacity ?? 0.5,
            focusRingWidth: modulesData.powermenu?.focusRingWidth ?? 4,
            overlayCapNear: modulesData.powermenu?.overlayCapNear ?? 0.85,
            overlayAddNear: modulesData.powermenu?.overlayAddNear ?? 0.05,
            overlayCapFar: modulesData.powermenu?.overlayCapFar ?? 0.9,
            overlayAddFar: modulesData.powermenu?.overlayAddFar ?? 0.24,
            optionMargin: modulesData.powermenu?.optionMargin ?? -6,
            rebootHueOffset: modulesData.powermenu?.rebootHueOffset ?? 120
        })

    readonly property var musicPlayer: ({
            shuffleOnStart: modulesData.musicPlayer?.shuffleOnStart ?? true,
            ambientGlowOpacity: modulesData.musicPlayer?.ambientGlowOpacity ?? 0.14,
            artRadius: modulesData.musicPlayer?.artRadius ?? 12,
            progressHeight: modulesData.musicPlayer?.progressHeight ?? 4,
            progressRadius: modulesData.musicPlayer?.progressRadius ?? 2,
            controlSize: modulesData.musicPlayer?.controlSize ?? 32,
            controlIconSize: modulesData.musicPlayer?.controlIconSize ?? 18,
            cornerRadius: modulesData.musicPlayer?.cornerRadius ?? 24,
            titleFont: modulesData.musicPlayer?.titleFont ?? "Instrument Serif",
            bodyFont: modulesData.musicPlayer?.bodyFont ?? "Hanken Grotesk",
            idleTimeoutMs: modulesData.musicPlayer?.idleTimeoutMs ?? 3000,
            seekStepMs: modulesData.musicPlayer?.seekStepMs ?? 5000,
            volumeStep: modulesData.musicPlayer?.volumeStep ?? 0.05,
            topRadius: modulesData.musicPlayer?.topRadius ?? 22,
            iconBoxSize: modulesData.musicPlayer?.iconBoxSize ?? 24,
            searchHeight: modulesData.musicPlayer?.searchHeight ?? 58,
            searchRadius: modulesData.musicPlayer?.searchRadius ?? 18,
            searchIconBox: modulesData.musicPlayer?.searchIconBox ?? 34,
            searchIconRadius: modulesData.musicPlayer?.searchIconRadius ?? 12,
            rowHeight: modulesData.musicPlayer?.rowHeight ?? 44,
            controlButtonWidth: modulesData.musicPlayer?.controlButtonWidth ?? 48,
            controlSpacing: modulesData.musicPlayer?.controlSpacing ?? 8,
            progressHandleHeight: modulesData.musicPlayer?.progressHandleHeight ?? 22,
            progressTrackHeight: modulesData.musicPlayer?.progressTrackHeight ?? 2,
            progressDotSize: modulesData.musicPlayer?.progressDotSize ?? 10,
            progressDotRadius: modulesData.musicPlayer?.progressDotRadius ?? 5,
            cardInnerRadius: modulesData.musicPlayer?.cardInnerRadius ?? 26,
            listSpacing: modulesData.musicPlayer?.listSpacing ?? 4,
            listRowHeight: modulesData.musicPlayer?.listRowHeight ?? 56,
            listRowRadius: modulesData.musicPlayer?.listRowRadius ?? 14,
            controlIconBox: modulesData.musicPlayer?.controlIconBox ?? 38,
            controlIconRadius: modulesData.musicPlayer?.controlIconRadius ?? 8,
            searchMargin: modulesData.musicPlayer?.searchMargin ?? 14,
            accentLightenStrong: modulesData.musicPlayer?.accentLightenStrong ?? 1.8,
            shadowDarken: modulesData.musicPlayer?.shadowDarken ?? 12,
            accentDarken: modulesData.musicPlayer?.accentDarken ?? 3,
            titleScale: modulesData.musicPlayer?.titleScale ?? 0.086,
            titleMax: modulesData.musicPlayer?.titleMax ?? 160,
            controlsLeftMargin: modulesData.musicPlayer?.controlsLeftMargin ?? 12,
            trackLeftMargin: modulesData.musicPlayer?.trackLeftMargin ?? 24,
            trackRightMargin: modulesData.musicPlayer?.trackRightMargin ?? 16,
            progressDotOffsetX: modulesData.musicPlayer?.progressDotOffsetX ?? 5,
            progressDotOffsetY: modulesData.musicPlayer?.progressDotOffsetY ?? -4,
            controlRightMargin: modulesData.musicPlayer?.controlRightMargin ?? 8,
            accentLighten: modulesData.musicPlayer?.accentLighten ?? 1.6,
            listWidthRatio: modulesData.musicPlayer?.listWidthRatio ?? 0.5,
            listMaxWidth: modulesData.musicPlayer?.listMaxWidth ?? 760,
            listMargin: modulesData.musicPlayer?.listMargin ?? 18,
            listLeftMargin: modulesData.musicPlayer?.listLeftMargin ?? 4,
            rowLeftMargin: modulesData.musicPlayer?.rowLeftMargin ?? 10,
            rowRightMargin: modulesData.musicPlayer?.rowRightMargin ?? 14
        })

    readonly property var services: ({
            polling: {
                audio: servicesData.polling?.audio ?? 500,
                controlCenterRuntime: servicesData.polling?.controlCenterRuntime ?? 1000,
                brightness: servicesData.polling?.brightness ?? 250,
                keyboard: servicesData.polling?.keyboard ?? 1000,
                networkSaved: servicesData.polling?.networkSaved ?? 10000,
                networkStatus: servicesData.polling?.networkStatus ?? 10000,
                networkSpeed: servicesData.polling?.networkSpeed ?? 2000,
                notifications: servicesData.polling?.notifications ?? 30000,
                powerProfile: servicesData.polling?.powerProfile ?? 10000,
                vpn: servicesData.polling?.vpn ?? 10000,
                systemUsage: servicesData.polling?.systemUsage ?? 5000,
                systemUsageOpen: servicesData.polling?.systemUsageOpen ?? 1000,
                playersPosition: servicesData.polling?.playersPosition ?? 500,
                playersDbusRetry: servicesData.polling?.playersDbusRetry ?? 2000,
                musicShuffleFlash: servicesData.polling?.musicShuffleFlash ?? 600,
                musicSocketRetry: servicesData.polling?.musicSocketRetry ?? 250,
                lyricsLoad: servicesData.polling?.lyricsLoad ?? 600,
                lyricsPoll: servicesData.polling?.lyricsPoll ?? 5000,
                lyricsRetry: servicesData.polling?.lyricsRetry ?? 1500,
                wallpaperThumbs: servicesData.polling?.wallpaperThumbs ?? 1500,
                kdeconnect: servicesData.polling?.kdeconnect ?? 15000,
                kdeconnectOpen: servicesData.polling?.kdeconnectOpen ?? 3000
            }
        })

    // ============================================================
    //  FILE WATCHERS
    // ============================================================

    function _loadFile(fv, setter, name) {
        try {
            const parsed = JSON.parse(fv.text());
            setter(parsed);
        } catch (e) {
            console.warn("Config", `Failed to parse ${name}: ${e?.message ?? e}`);
            setter({});
        }
    }

    function _loadFailed(setter, name, err) {
        if (err !== FileViewError.FileNotFound)
            console.warn("Config", `Failed to read ${name}: ${FileViewError.toString(err)}`);
        setter({});
    }

    FileView {
        id: appearanceFile
        path: `${root._cfgHome()}/quickshell/config/appearance.json`
        watchChanges: true
        onLoaded: root._loadFile(appearanceFile, v => root.rawAppearanceData = v, "appearance.json")
        onFileChanged: reload()
        onLoadFailed: err => root._loadFailed(v => root.rawAppearanceData = v, "appearance.json", err)
    }

    FileView {
        id: barFile
        path: `${root._cfgHome()}/quickshell/config/bar.json`
        watchChanges: true
        onLoaded: root._loadFile(barFile, v => root.rawBarData = v, "bar.json")
        onFileChanged: reload()
        onLoadFailed: err => root._loadFailed(v => root.rawBarData = v, "bar.json", err)
    }

    FileView {
        id: uiFile
        path: `${root._cfgHome()}/quickshell/config/ui.json`
        watchChanges: true
        onLoaded: root._loadFile(uiFile, v => root.rawUiData = v, "ui.json")
        onFileChanged: reload()
        onLoadFailed: err => root._loadFailed(v => root.rawUiData = v, "ui.json", err)
    }

    FileView {
        id: modulesFile
        path: `${root._cfgHome()}/quickshell/config/modules.json`
        watchChanges: true
        onLoaded: root._loadFile(modulesFile, v => root.rawModulesData = v, "modules.json")
        onFileChanged: reload()
        onLoadFailed: err => root._loadFailed(v => root.rawModulesData = v, "modules.json", err)
    }

    FileView {
        id: notificationsFile
        path: `${root._cfgHome()}/quickshell/config/notifications.json`
        watchChanges: true
        onLoaded: root._loadFile(notificationsFile, v => root.rawNotificationsData = v, "notifications.json")
        onFileChanged: reload()
        onLoadFailed: err => root._loadFailed(v => root.rawNotificationsData = v, "notifications.json", err)
    }

    FileView {
        id: pathsFile
        path: `${root._cfgHome()}/quickshell/config/paths.json`
        watchChanges: true
        onLoaded: root._loadFile(pathsFile, v => root.rawPathsData = v, "paths.json")
        onFileChanged: reload()
        onLoadFailed: err => root._loadFailed(v => root.rawPathsData = v, "paths.json", err)
    }

    FileView {
        id: servicesFile
        path: `${root._cfgHome()}/quickshell/config/services.json`
        watchChanges: true
        onLoaded: root._loadFile(servicesFile, v => root.rawServicesData = v, "services.json")
        onFileChanged: reload()
        onLoadFailed: err => root._loadFailed(v => root.rawServicesData = v, "services.json", err)
    }

    FileView {
        id: colorsFile
        path: `${root._cfgHome()}/quickshell/config/colors.json`
        watchChanges: true
        onLoaded: root._loadFile(colorsFile, v => root.rawColorsData = v, "colors.json")
        onFileChanged: reload()
        onLoadFailed: err => root._loadFailed(v => root.rawColorsData = v, "colors.json", err)
    }

    FileView {
        id: userFile
        path: `${root._cfgHome()}/quickshell/config/user.json`
        watchChanges: true
        onLoaded: root._loadFile(userFile, v => root.userData = v, "user.json")
        onFileChanged: reload()
        onLoadFailed: err => {
            if (err !== FileViewError.FileNotFound)
                console.warn("Config", `Failed to read user.json: ${FileViewError.toString(err)}`);
            root.userData = {};
        }
    }
}
