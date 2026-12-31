#!/usr/bin/env python3
"""Generate the user-facing JSON schema and runtime allowlist.

The internal defaults remain the source of truth for values. PUBLIC_FIELDS is
an explicit editing-surface allowlist so private implementation constants do
not accidentally become user settings just because they exist in a defaults
file.
"""
from __future__ import annotations

import json
from pathlib import Path
from typing import Any

ROOT = Path(__file__).resolve().parents[1]
CONFIG = ROOT / "config"
SCHEMA_OUTPUT = CONFIG / "user.schema.json"
OPTIONS_OUTPUT = CONFIG / "UserConfigOptions.js"

GROUPS = {
    "appearance": ("appearance.json", "Shared appearance tokens and semantic animation policy."),
    "bar": ("bar.json", "Top-bar and bar-panel layout and presentation."),
    "ui": ("ui.json", "Shared popup, OSD, panel, window and Control Center presentation."),
    "modules": ("modules.json", "Per-module behavior and selected component sizing."),
    "notifications": ("notifications.json", "Notification presentation and lifetime behavior."),
    "paths": ("paths.json", "User-owned folders, media, profile, sound and integration paths."),
    "services": ("services.json", "Advanced service polling intervals; change only when you understand the trade-off."),
}

# True includes a complete subtree. Nested dictionaries select only the named
# children. Keep this explicit: adding an internal default must not silently
# expand the public configuration API.
PUBLIC_FIELDS: dict[str, Any] = {
    "appearance": {
        "fontFamily": True, "materialIconFont": True, "opacity": True,
        "radius": {"xs": True, "s": True, "m": True, "l": True, "xl": True, "full": True, "keycap": True},
        "spacing": {"micro": True, "tiny": True, "small": True, "medium": True, "large": True, "huge": True},
        "typography": {"titleLarge": True, "titleMedium": True, "bodyLarge": True, "bodyMedium": True, "bodySmall": True, "labelSmall": True},
        "stateOpacity": {"hover": True, "focus": True, "pressed": True, "disabled": True, "selected": True, "dim": True},
        "transparency": {"full": True, "medium": True},
        "border": {"standard": True, "emphasis": True},
        "colors": {"white": True, "cream": True, "accent": True, "success": True, "background": True},
        "anim": {"enabled": True, "scale": {"pressed": True, "hover": True}, "presets": True, "feature": {"ripple": True}},
    },
    "bar": {
        "height": True, "padding": True,
        "workspaces": {"animationDuration": True, "workspaceSize": True, "spacing": True, "fontPixelSize": True},
        "islands": {"spacing": True, "leftHeight": True, "centerHeight": True, "rightHeight": True, "mediaHeight": True},
        "clock": {"fontPixelSize": True, "datePixelSize": True, "fontFamily": True, "dateOpacity": True},
        "battery": {"minPillWidth": True, "pillHeight": True, "chargingPulseDuration": True, "expandTimeoutMs": True},
        "mediaPlayer": {"artSize": True, "artRadius": True, "controlIconSize": True, "progressWidth": True},
        "popup": {"networkWidth": True, "defaultWidth": True},
    },
    "ui": {
        "controlCenter": {"profileName": True, "profileQuote": True, "width": True, "maxHeight": True, "padding": True, "spacing": True, "margin": True, "widgetSpacing": True, "cornerRadius": True, "headerAvatarLarge": True, "headerTimeSize": True, "headerDateSize": True, "sleepButtonSize": True, "toggleSize": True, "mediaArtSize": True, "menuSpacing": True, "menuOptionHeight": True, "menuMarginH": True, "menuMarginV": True, "menuRowMarginH": True},
        "popup": {"backgroundOpacity": True, "cornerRadius": True, "contentMargin": True, "searchHeight": True, "searchRadius": True, "itemHeight": True, "itemTitleSize": True, "buttonHeight": True, "animationDuration": True},
        "osd": {"width": True, "height": True, "padding": True, "cornerRadius": True, "iconSize": True, "titleSize": True, "bodySize": True, "opacity": True, "sliderHeight": True, "volumeMax": True, "brightnessMax": True, "keyboard": {"iconSize": True, "titleSize": True}},
        "window": {"margin": True, "omniboxWidth": True},
        "panel": {"networkWidth": True, "cornerRadius": True, "padding": True, "spacing": True, "headerTitleSize": True, "itemRadius": True, "itemPadding": True, "toggleWidth": True, "toggleHeight": True, "emptyIconSize": True, "actionButtonHeight": True, "dialogWidth": True},
    },
    "modules": {
        "omnibox": {"enabled": True, "width": True, "height": True, "maxResults": True, "terminalCommand": True, "browserCommand": True, "terminalLauncherCommand": True, "webSearchUrl": True},
        "osd": {"defaultTimeoutMs": True, "volumeTimeoutMs": True, "brightnessTimeoutMs": True, "micTimeoutMs": True, "keyboardTimeoutMs": True, "playerctlTimeoutMs": True, "translatorTimeoutMs": True, "screenRecorderTimeoutMs": True},
        "clipboard": {"itemHeight": True, "searchHeight": True, "imageHeight": True},
        "screenRecorder": {"copyToClipboard": True},
        "audioMixer": {"rowHeight": True, "unityVolume": True, "wheelStepPercent": True},
        "emojies": {"maxRecent": True},
        "wallpaperSelector": {"thumbnailRadius": True, "previewTransitionMs": True, "carouselMoveDurationMs": True, "swatchSize": True},
        "keybinds": {"width": True, "height": True},
        "systemd": {"logLines": True, "activityLines": True, "defaultTimeMode": True},
        "powermenu": {"buttonSize": True, "buttonRadius": True, "buttonSpacing": True, "overlayOpacity": True, "opacity": True},
        "musicPlayer": {"listOrder": True, "sortDirection": True, "ambientGlowOpacity": True, "artRadius": True, "controlSize": True, "titleFont": True, "bodyFont": True, "idleTimeoutMs": True, "seekStepMs": True, "volumeStep": True, "topRadius": True, "searchHeight": True, "searchRadius": True, "rowHeight": True, "listWidthRatio": True, "listMaxWidth": True, "listSpacing": True, "listRowHeight": True, "listRowRadius": True},
        "translator": {"opacity": True},
        "kdeconnect": {"feedbackMs": True},
    },
    "notifications": {"popupWidth": True, "popupWindowHeight": True, "timeoutMs": True, "opacity": True, "entryAnimationDuration": True, "exitAnimationDuration": True, "cornerRadius": True, "iconSize": True, "titleSize": True, "bodySize": True, "actionHeight": True, "actionRadius": True, "actionFontSize": True, "swipeThreshold": True, "progressHeight": True},
    "paths": {"recordingsDir": True, "profileImage": True, "keybindsConfig": True, "clipboardCacheDir": True, "musicDir": True, "wallpapersDir": True, "notifDefaultSound": True, "notifInternetOnSound": True, "notifInternetOffSound": True, "monitorBacklights": True},
    "services": {"polling": {"audio": True, "brightness": True, "keyboard": True, "networkSaved": True, "networkStatus": True, "networkSpeed": True, "notifications": True, "powerProfile": True, "vpn": True, "systemUsage": True, "systemUsageOpen": True, "playersPosition": True, "playersDbusRetry": True, "musicShuffleFlash": True, "musicSocketRetry": True, "lyricsLoad": True, "lyricsPoll": True, "lyricsRetry": True, "wallpaperThumbs": True, "kdeconnect": True, "kdeconnectOpen": True}},
}

for _path, _names in {'bar.clock': ['colonBlinkInterval'], 'bar.popup': ['closeTimerInterval'], 'bar.kdeconnectPanel': ['lowBatteryPercent'], 'modules.omnibox': ['fileSearchMaxResults', 'fileSearchDebounceMs', 'fileSearchExclude', 'fileSearchCommand', 'calculatorPrecision', 'imageSearchUpload', 'imageSearchHosts'], 'modules.osd': ['volumeStep', 'brightnessStep'], 'modules.screenRecorder': ['width', 'crf', 'preset'], 'modules.powermenu': ['suspendCommand', 'poweroffCommand', 'rebootCommand'], 'modules.translator': ['arabicTarget', 'defaultTarget'], 'modules.systemd': ['listWidth', 'clockFormat', 'successColor', 'warningColor'], 'notifications': ['historyLimit', 'historyTime24Hour']}.items():
    _node = PUBLIC_FIELDS
    for _part in _path.split("."):
        _node = _node.setdefault(_part, {})
    _node.update({name: True for name in _names})

DESCRIPTIONS = {
    "modules.osd.volumeStep": "Volume change per step, in percent (1 to 100).",
    "modules.osd.brightnessStep": "Brightness change per step, in percent (1 to 100).",
    "modules.screenRecorder.width": "Recording width in pixels; height follows the screen ratio.",
    "modules.screenRecorder.crf": "x264 quality from 0 to 51. Lower is better quality and a bigger file.",
    "modules.screenRecorder.preset": "x264 speed preset. Slower presets give smaller files and use more CPU.",
    "modules.translator.arabicTarget": "Language code used when the text is Arabic.",
    "modules.translator.defaultTarget": "Language code used for all other text.",
    "modules.omnibox.imageSearchUpload": "Allow image search to upload the clipboard image to a public file host.",
    "modules.omnibox.imageSearchHosts": "Hosts that may be tried, from: catbox, tmpfiles, uguu, 0x0. They are tried in that fixed order.",
    "notifications.historyLimit": "How many notifications the history keeps.",
    "appearance.opacity": "Base opacity for surfaces that use the shared appearance opacity token. Range: 0–1.",
    "appearance.fontFamily": "Default text font family. The font must be installed on the system.",
    "appearance.materialIconFont": "Font family used for Material Design Icons glyphs; it must contain the expected glyph set.",
    "appearance.spacing": "Global spacing scale in pixels. Change a tier to adjust components that use that shared token.",
    "appearance.radius": "Global corner-radius scale in pixels. Component-specific radii may intentionally differ.",
    "appearance.typography": "Shared typography roles. Each role has a pixel size and a Qt font weight name.",
    "appearance.stateOpacity": "Semantic opacity values for hover, focus, selection, disabled and related states. Range: 0–1.",
    "appearance.transparency": "Shared surface transparency levels. Range: 0–1.",
    "appearance.animation": "Global animation policy. Presets are semantic; change a preset rather than individual components.",
    "appearance.animation.enabled": "Turn shell animations on or off globally. Actions still execute immediately when motion is disabled.",
    "appearance.animation.presets": "Semantic motion presets. Each preset supports duration in milliseconds, easing and a six-number cubic Bézier curve.",
    "appearance.colors": "Fixed feature palette retained for the music player and selected status roles. Wallpaper-derived shell colors remain generated by Matugen.",
    "bar": "Bar dimensions and visible widget tuning. Values are pixels unless their names state otherwise.",
    "modules.omnibox.terminalCommand": "Terminal command as an argument array. Use one array item per argument; do not put shell operators here.",
    "modules.omnibox.browserCommand": "Browser/open command as consumed by the omnibox launcher.",
    "modules.musicPlayer.listOrder": "How the library is listed: shuffled, by name (A to Z) or by date modified.",
    "modules.musicPlayer.sortDirection": "Ascending is A to Z or oldest first; descending is Z to A or newest first. Ignored when shuffled.",
    "modules.musicPlayer.seekStepMs": "Seek step in milliseconds.",
    "modules.musicPlayer.idleTimeoutMs": "Idle timeout in milliseconds for the Now Playing view.",
    "modules.wallpaperSelector.previewTransitionMs": "Wallpaper preview transition duration in milliseconds.",
    "notifications.timeoutMs": "Default notification lifetime in milliseconds.",
    "paths.musicDir": "Music library folder. Supports ~/ expansion.",
    "paths.wallpapersDir": "Wallpaper library folder. Supports ~/ expansion.",
    "paths.recordingsDir": "Screen-recording output folder. Supports ~/ expansion.",
    "paths.keybindsConfig": "Lua keybind configuration file read by the keybind viewer.",
    "paths.monitorBacklights": "Map output names to backlight device names. Keys vary by machine; do not copy another machine's map.",
    "services.polling": "Advanced polling intervals in milliseconds. Values are clamped to 50–600000 ms. Higher frequency can increase CPU, D-Bus and process load.",
}

EASING_NAMES = ["Linear", "InQuad", "OutQuad", "InCubic", "OutCubic", "InOutQuad", "InOutCubic", "InOutSine", "OutBack"]


def load_defaults() -> dict[str, Any]:
    return {group: json.loads((CONFIG / filename).read_text(encoding="utf-8"))
            for group, (filename, _) in GROUPS.items()}


def select_tree(value: Any, selector: Any, path: str) -> Any:
    if selector is True:
        if path == "paths.monitorBacklights":
            return {}
        return value
    if not isinstance(value, dict) or not isinstance(selector, dict):
        raise TypeError(f"Invalid public field selector at {path}")
    selected = {}
    for key, child_selector in selector.items():
        if key not in value:
            raise KeyError(f"Public field not found in defaults: {path}.{key}")
        child_path = f"{path}.{key}" if path else key
        selected[key] = select_tree(value[key], child_selector, child_path) if isinstance(child_selector, dict) or child_selector is True else value[key]
    return selected


def public_defaults(defaults: dict[str, Any]) -> dict[str, Any]:
    return {group: select_tree(defaults[group], selector, group)
            for group, selector in PUBLIC_FIELDS.items()}


def numeric_constraints(path: str) -> dict[str, Any]:
    leaf = path.rsplit(".", 1)[-1]
    if "opacity" in leaf.lower():
        return {"minimum": 0, "maximum": 1}
    if leaf in {"duration", "timeoutMs", "defaultTimeoutMs", "seekStepMs", "idleTimeoutMs", "feedbackMs"} or leaf.endswith(("Duration", "DurationMs", "TimeoutMs", "DelayMs", "IntervalMs", "StepMs", "PulseDuration", "TransitionMs")):
        return {"minimum": 0, "maximum": 60000}
    if leaf in {"listWidthRatio", "swipeThreshold", "ambientGlowOpacity", "openScaleX", "hideScale", "volumeStep"}:
        return {"minimum": 0, "maximum": 1}
    if path.endswith(".feature.ripple"):
        return {"minimum": 0, "maximum": 60000}
    if ".stateOpacity." in path or ".transparency." in path:
        return {"minimum": 0, "maximum": 1}
    if (".anim.scale." in path or ".animation.scale." in path) or (".workspaces." in path and leaf in {"hoverScale", "pressScale"}):
        return {"minimum": 0.1, "maximum": 2}
    if path.startswith("services.polling."):
        return {"minimum": 50, "maximum": 600000}
    return {}


def make_schema(value: Any, path: str = "") -> dict[str, Any]:
    if isinstance(value, dict):
        props = {}
        for key, child in value.items():
            if key.startswith("_"):
                continue
            child_path = f"{path}.{key}" if path else key
            props[key] = make_schema(child, child_path)
        result: dict[str, Any] = {
            "type": "object",
            "properties": props,
            "patternProperties": {"^_": {}},
            "additionalProperties": False,
            "description": DESCRIPTIONS.get(path, "Optional override. Omit it to inherit the internal default."),
        }
        if path == "paths.monitorBacklights":
            result["additionalProperties"] = {"type": "string"}
            result.pop("properties", None)
            result["description"] = DESCRIPTIONS[path]
        return result
    if isinstance(value, list):
        item = {"type": "string"} if value and isinstance(value[0], str) else {}
        result = {
            "type": "array",
            "items": item,
            "default": value,
            "description": DESCRIPTIONS.get(path, "Arrays replace the default array as a whole; they are not merged by index."),
        }
        if path.endswith(".curve") or path.endswith(".exitCurve"):
            result.update({"items": {"type": "number", "minimum": 0, "maximum": 1}, "minItems": 6, "maxItems": 6})
        return result
    if isinstance(value, bool):
        return {"type": "boolean", "default": value, "description": DESCRIPTIONS.get(path, "Optional override; omitted values inherit the internal default.")}
    if isinstance(value, (int, float)):
        result = {"type": "integer" if isinstance(value, int) else "number", "default": value,
                  "description": DESCRIPTIONS.get(path, "Optional numeric override. Geometry is in pixels; durations are milliseconds.")}
        result.update(numeric_constraints(path))
        return result
    if isinstance(value, str):
        result = {"type": "string", "default": value,
                  "description": DESCRIPTIONS.get(path, "Optional string override; omitted values inherit the internal default.")}
        if path.endswith(".easing") or path.endswith(".exitEasing"):
            result["enum"] = EASING_NAMES
        if path == "modules.screenRecorder.preset":
            result["enum"] = ["ultrafast", "superfast", "veryfast", "faster", "fast", "medium", "slow"]
        if path.endswith(".listOrder"):
            result["enum"] = ["shuffle", "name", "modified"]
        if path.endswith(".sortDirection"):
            result["enum"] = ["ascending", "descending"]
        return result
    raise TypeError(f"Unsupported JSON default at {path}: {type(value).__name__}")


def main() -> None:
    defaults = load_defaults()
    selected = public_defaults(defaults)

    # Public JSON uses `animation`; QML retains the historical internal `anim`
    # property so the animation framework and its consumers stay stable.
    schema_groups = json.loads(json.dumps(selected))
    schema_groups["appearance"]["animation"] = schema_groups["appearance"].pop("anim")

    properties = {
        "$schema": {"type": "string", "const": "./user.schema.json", "description": "Editor schema association. Keep this value as written."},
        "schemaVersion": {"type": "integer", "const": 2, "description": "User configuration schema version. Do not change manually."},
    }
    for group, (_, description) in GROUPS.items():
        schema = make_schema(schema_groups[group], group)
        schema["description"] = description + " Omit settings you do not need to change."
        properties[group] = schema

    schema = {
        "$schema": "https://json-schema.org/draft/2020-12/schema",
        "title": "geno-dots user configuration",
        "description": "Sparse schemaVersion 2 user overrides. Omitted settings inherit internal defaults; arrays replace as a whole. Only documented public settings are accepted.",
        "type": "object",
        "required": ["schemaVersion"],
        "properties": properties,
        "patternProperties": {"^_": {}},
        "additionalProperties": False,
    }
    SCHEMA_OUTPUT.write_text(json.dumps(schema, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")

    options_json = json.dumps(selected, indent=2, ensure_ascii=False)
    OPTIONS_OUTPUT.write_text(
        ".pragma library\n\n// Generated by scripts/generate-user-schema.py. Do not edit by hand.\n"
        "var publicDefaults = " + options_json + ";\n",
        encoding="utf-8",
    )
    print(f"Generated {SCHEMA_OUTPUT.relative_to(ROOT)} and {OPTIONS_OUTPUT.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
