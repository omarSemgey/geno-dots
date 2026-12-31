.pragma library

// Single-format user configuration loader. Only schemaVersion 2 is accepted.

function isObject(value) {
    return value !== null && typeof value === "object" && !Array.isArray(value);
}

function clone(value) {
    if (Array.isArray(value))
        return value.map(clone);
    if (isObject(value)) {
        var out = {};
        Object.keys(value).forEach(function (key) { out[key] = clone(value[key]); });
        return out;
    }
    return value;
}

function parse(text) {
    try {
        var value = JSON.parse(text);
        if (!isObject(value))
            return { ok: false, error: "expected a JSON object at the top level" };
        return { ok: true, value: value };
    } catch (error) {
        return { ok: false, error: error && error.message ? error.message : String(error) };
    }
}

// user.json has one supported format: schemaVersion 2. There is deliberately
// no previous-format translator or implicit version detection. A null value means
// the file is absent and therefore no overrides are configured.
function normalize(data, warn) {
    if (!isObject(data)) {
        if (data !== undefined && data !== null)
            warn("user.json: expected a JSON object; ignoring the file contents");
        return {};
    }

    if (data.schemaVersion !== 2) {
        warn("user.json: schemaVersion must be 2; user overrides are ignored");
        return {};
    }

    var allowed = ["appearance", "bar", "ui", "modules", "notifications", "paths", "services"];
    var result = {};
    Object.keys(data).forEach(function (key) {
        if (key === "$schema" || key === "schemaVersion" || key.charAt(0) === "_")
            return;
        if (allowed.indexOf(key) < 0) {
            warn("user.json: unknown top-level key '" + key + "'; ignored");
            return;
        }
        if (!isObject(data[key])) {
            warn("user.json: '" + key + "' must be an object; ignored");
            return;
        }
        result[key] = clone(data[key]);
    });

    // Public naming stays friendly; the runtime keeps the `anim` accessor.
    if (result.appearance) {
        if (result.appearance.anim !== undefined) {
            warn("user.json: 'appearance.anim' is an internal name; use 'appearance.animation'. The key was ignored");
            delete result.appearance.anim;
        }
        if (result.appearance.animation !== undefined) {
            result.appearance.anim = result.appearance.animation;
            delete result.appearance.animation;
        }
    }
    return result;
}

function deepMerge(base, override) {
    if (!isObject(override))
        return clone(base || {});
    var out = isObject(base) ? clone(base) : {};
    Object.keys(override).forEach(function (key) {
        if (key.charAt(0) === "_")
            return;
        var value = override[key];
        if (isObject(value) && isObject(out[key]))
            out[key] = deepMerge(out[key], value);
        else
            out[key] = clone(value); // Arrays replace, never merge by index.
    });
    return out;
}

function numberBounds(path) {
    var leaf = path.slice(path.lastIndexOf(".") + 1);
    if (/opacity$/i.test(leaf) || /opacity/i.test(leaf))
        return [0, 1];
    if (/^(duration|.*Duration|.*DurationMs|.*TimeoutMs|.*timeoutMs|.*DelayMs|.*IntervalMs|.*StepMs|.*PulseDuration)$/i.test(leaf))
        return [0, 60000];
    if (/^(listWidthRatio|swipeThreshold|ambientGlowOpacity|openScaleX|hideScale|volumeStep)$/i.test(leaf))
        return [0, 1];
    if (path.indexOf(".anim.feature.ripple") >= 0)
        return [0, 60000];
    if (path.indexOf(".stateOpacity.") >= 0 || path.indexOf(".transparency.") >= 0)
        return [0, 1];
    if ((path.indexOf(".anim.scale.") >= 0 || path.indexOf(".workspaces.") >= 0 && /Scale$/.test(leaf))
            && /^(pressed|hover|bouncePeak|popupOpen|full|hoverScale|pressScale)$/i.test(leaf))
        return [0.1, 2];
    if (path.indexOf("services.polling.") === 0)
        return [50, 600000];
    if (path.indexOf(".curve[") >= 0 || path.indexOf(".exitCurve[") >= 0)
        return [0, 1];
    if (/^(audio|brightness|keyboard|networkSaved|networkStatus|networkSpeed|notifications|powerProfile|vpn|systemUsage|systemUsageOpen|playersPosition|playersDbusRetry|musicShuffleFlash|musicSocketRetry|lyricsLoad|lyricsPoll|lyricsRetry|wallpaperThumbs|controlCenterRuntime|kdeconnect|kdeconnectOpen)$/i.test(leaf)
            && path.indexOf("services.polling.") === 0)
        return [50, 600000];
    return null;
}

function validateNode(defaultValue, overrideValue, path, warn) {
    if (isObject(defaultValue)) {
        if (!isObject(overrideValue)) {
            warn(path + ": expected an object; using the default");
            return undefined;
        }
        var out = {};
        var dynamicMap = path === "paths.monitorBacklights";
        Object.keys(overrideValue).forEach(function (key) {
            if (key.charAt(0) === "_")
                return;
            if (!Object.prototype.hasOwnProperty.call(defaultValue, key) && !dynamicMap) {
                warn(path + "." + key + ": unknown setting; ignored");
                return;
            }
            var base = dynamicMap ? "" : defaultValue[key];
            var value = overrideValue[key];
            if (dynamicMap) {
                if (typeof value !== "string") {
                    warn(path + "." + key + ": expected a string; ignored");
                    return;
                }
                out[key] = value;
                return;
            }
            var validated = validateNode(base, value, path + "." + key, warn);
            if (validated !== undefined)
                out[key] = validated;
        });
        return out;
    }

    if (Array.isArray(defaultValue)) {
        if (!Array.isArray(overrideValue)) {
            warn(path + ": expected an array; using the default");
            return undefined;
        }
        var expectedType = defaultValue.length > 0 ? typeof defaultValue[0]
            : (/Command$/.test(path) ? "string" : null);
        for (var i = 0; i < overrideValue.length; i++) {
            if (expectedType && typeof overrideValue[i] !== expectedType) {
                warn(path + "[" + i + "]: expected " + expectedType + "; the whole array override was ignored");
                return undefined;
            }
            if (typeof overrideValue[i] === "number" && !Number.isFinite(overrideValue[i])) {
                warn(path + "[" + i + "]: expected a finite number; the whole array override was ignored");
                return undefined;
            }
        }
        if (/\.(exit)?[Cc]urve$/.test(path) && (overrideValue.length !== 6 || overrideValue.some(function (v) { return typeof v !== "number" || v < 0 || v > 1; }))) {
            warn(path + ": a Bézier curve must contain six numbers between 0 and 1; using the default");
            return undefined;
        }
        return clone(overrideValue);
    }

    if (typeof defaultValue === "number") {
        if (typeof overrideValue !== "number" || !Number.isFinite(overrideValue)) {
            warn(path + ": expected a finite number; using the default");
            return undefined;
        }
        // JSON can't tell 1.0 from 1, so opacities with a whole default must still accept decimals.
        if (Number.isInteger(defaultValue) && !Number.isInteger(overrideValue) && !/opacity|\.transparency\./i.test(path)) {
            warn(path + ": expected an integer; using the default");
            return undefined;
        }
        var bounds = numberBounds(path);
        if (bounds) {
            var clamped = Math.max(bounds[0], Math.min(bounds[1], overrideValue));
            if (clamped !== overrideValue)
                warn(path + ": value " + overrideValue + " is outside " + bounds[0] + ".." + bounds[1] + "; clamped to " + clamped);
            return clamped;
        }
        return overrideValue;
    }

    if (typeof defaultValue !== typeof overrideValue) {
        warn(path + ": expected " + typeof defaultValue + "; using the default");
        return undefined;
    }

    if (typeof defaultValue === "string" && /\.((exit)?[Ee]asing)$/.test(path)) {
        var easingNames = ["Linear", "InQuad", "OutQuad", "InCubic", "OutCubic", "InOutQuad", "InOutCubic", "InOutSine", "OutBack"];
        if (easingNames.indexOf(overrideValue) < 0) {
            warn(path + ": unsupported easing '" + overrideValue + "'; using the default");
            return undefined;
        }
    }

    var choices = { "modules.screenRecorder.preset": ["ultrafast", "superfast", "veryfast", "faster", "fast", "medium", "slow"], "modules.musicPlayer.listOrder": ["shuffle", "name", "modified"], "modules.musicPlayer.sortDirection": ["ascending", "descending"] }[path];
    if (choices && choices.indexOf(overrideValue) < 0) {
        warn(path + ": expected one of " + choices.join(", ") + "; using the default");
        return undefined;
    }

    return overrideValue;
}

function validate(normalized, defaults, warn) {
    var result = {};
    Object.keys(defaults).forEach(function (group) {
        if (normalized[group] === undefined)
            return;
        var validated = validateNode(defaults[group], normalized[group], group, warn);
        if (validated !== undefined)
            result[group] = validated;
    });
    return result;
}
