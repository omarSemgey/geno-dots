#!/usr/bin/env node
/** Exercise the exact pure-JavaScript config helpers used by Config.qml. */
import assert from "node:assert/strict";
import fs from "node:fs";
import vm from "node:vm";
import path from "node:path";
import { fileURLToPath } from "node:url";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");
const readJson = (relative) => JSON.parse(fs.readFileSync(path.join(root, relative), "utf8"));
function loadQmlLibrary(relative) {
  const source = fs.readFileSync(path.join(root, relative), "utf8").replace(/^\.pragma library\s*/, "");
  const context = { console, Number, Math, Object, Array, JSON };
  vm.createContext(context);
  vm.runInContext(source, context, { filename: relative });
  return context;
}
const userConfig = loadQmlLibrary("config/UserConfig.js");
const optionsModule = loadQmlLibrary("config/UserConfigOptions.js");
const schema = readJson("config/user.schema.json");
assert.deepEqual(schema.required, ["schemaVersion"]);
const publicDefaults = optionsModule.publicDefaults;
const defaults = {
  appearance: readJson("config/appearance.json"),
  bar: readJson("config/bar.json"),
  ui: readJson("config/ui.json"),
  modules: readJson("config/modules.json"),
  notifications: readJson("config/notifications.json"),
  paths: readJson("config/paths.json"),
  services: readJson("config/services.json"),
};
const warnNone = (messages, message) => messages.push(message);
const effectiveFor = (overrides) => Object.fromEntries(Object.entries(defaults).map(([group, value]) => [
  group,
  userConfig.deepMerge(value, overrides[group] ?? {}),
]));

// The generated public allowlist must stay value-identical to internal defaults.
for (const [group, publicGroup] of Object.entries(publicDefaults)) {
  const walk = (partial, complete, path = group) => {
    for (const [key, value] of Object.entries(partial)) {
      if (path === "paths" && key === "monitorBacklights") continue; // device-specific map is deliberately empty
      assert.ok(Object.hasOwn(complete, key), `${path}.${key} missing from internal defaults`);
      if (value && typeof value === "object" && !Array.isArray(value)) walk(value, complete[key], `${path}.${key}`);
      else assert.equal(JSON.stringify(value), JSON.stringify(complete[key]), `stale generated default: ${path}.${key}`);
    }
  };
  walk(publicGroup, defaults[group]);
}

// A checked-in sparse user file must validate without warnings and preserve user choices.
const shipped = readJson("config/user.json");
assert.equal(shipped.schemaVersion, 2);
assert.equal(shipped.$schema, "./user.schema.json");
const warnings = [];
const normalized = userConfig.normalize(shipped, (m) => warnings.push(m));
const validated = userConfig.validate(normalized, publicDefaults, (m) => warnings.push(m));
assert.equal(warnings.length, 0, warnings.join("\n"));
const effective = effectiveFor(validated);
assert.equal(effective.ui.controlCenter.profileName, shipped.ui.controlCenter.profileName);
assert.equal(effective.modules.omnibox.browserCommand, shipped.modules.omnibox.browserCommand);
assert.equal(effective.modules.musicPlayer.seekStepMs, defaults.modules.musicPlayer.seekStepMs);
assert.equal(effective.modules.osd.translatorTimeoutMs, defaults.modules.osd.translatorTimeoutMs);
assert.equal(effective.modules.wallpaperSelector.carouselMoveDurationMs, defaults.modules.wallpaperSelector.carouselMoveDurationMs);
assert.equal(effective.paths.keybindsConfig, shipped.paths.keybindsConfig);

// Sparse overrides work across every public domain and inherit every omitted value.
const sparse = {
  $schema: "./user.schema.json", schemaVersion: 2,
  appearance: { spacing: { medium: 20 }, animation: { enabled: false, presets: { quick: { duration: 75, easing: "OutQuad" } } } },
  bar: { height: 42 },
  ui: { popup: { cornerRadius: 16 } },
  modules: { omnibox: { maxResults: 12, terminalCommand: ["alacritty", "-e"] } },
  notifications: { timeoutMs: 9000 },
  paths: { musicDir: "~/Audio" },
  services: { polling: { audio: 1000 } },
};
const sparseWarnings = [];
const sparseOverrides = userConfig.validate(userConfig.normalize(sparse, (m) => sparseWarnings.push(m)), publicDefaults, (m) => sparseWarnings.push(m));
assert.equal(sparseWarnings.length, 0, sparseWarnings.join("\n"));
const sparseEffective = effectiveFor(sparseOverrides);
assert.equal(sparseEffective.appearance.spacing.medium, 20);
assert.equal(sparseEffective.appearance.anim.enabled, false);
assert.equal(sparseEffective.appearance.anim.presets.quick.duration, 75);
assert.equal(sparseEffective.bar.height, 42);
assert.equal(sparseEffective.ui.popup.cornerRadius, 16);
assert.equal(sparseEffective.modules.omnibox.maxResults, 12);
assert.deepEqual(JSON.parse(JSON.stringify(sparseEffective.modules.omnibox.terminalCommand)), ["alacritty", "-e"]);
assert.equal(sparseEffective.notifications.timeoutMs, 9000);
assert.equal(sparseEffective.paths.musicDir, "~/Audio");
assert.equal(sparseEffective.services.polling.audio, 1000);
assert.equal(sparseEffective.modules.omnibox.height, defaults.modules.omnibox.height);

// Deep merge recurses through objects; arrays replace as a unit.
const merged = userConfig.deepMerge({ nested: { keep: 1 }, command: ["a", "b", "c"] }, { nested: { add: 2 }, command: ["z"] });
assert.deepEqual(JSON.parse(JSON.stringify(merged)), { nested: { keep: 1, add: 2 }, command: ["z"] });

// Validation is strict at the public boundary: private/internal and unknown fields are ignored.
const invalidWarnings = [];
const invalidInput = {
  schemaVersion: 2,
  appearance: {
    opacity: "opaque", spacing: { medium: 20 }, anim: { enabled: false },
    animation: { presets: { quick: { duration: 999999, easing: "Springy" } } },
  },
  modules: { typoOption: true, omnibox: { historyDayMs: 123, terminalCommand: ["good", 42] } },
};
const invalidNormalized = userConfig.normalize(invalidInput, (m) => invalidWarnings.push(m));
const invalidOverrides = userConfig.validate(invalidNormalized, publicDefaults, (m) => invalidWarnings.push(m));
const invalidEffective = effectiveFor(invalidOverrides);
assert.equal(invalidEffective.appearance.opacity, defaults.appearance.opacity);
assert.equal(invalidEffective.appearance.anim.presets.quick.duration, 60000);
assert.equal(invalidEffective.appearance.anim.presets.quick.easing, defaults.appearance.anim.presets.quick.easing);
assert.equal(invalidOverrides.modules.omnibox.terminalCommand, undefined);
assert.ok(invalidWarnings.some((m) => m.includes("internal name")));
assert.ok(invalidWarnings.some((m) => m.includes("unknown setting")));
assert.ok(invalidWarnings.some((m) => m.includes("expected a finite number")));
assert.ok(invalidWarnings.some((m) => m.includes("clamped")));
assert.ok(invalidWarnings.some((m) => m.includes("unsupported easing")));
assert.ok(invalidWarnings.some((m) => m.includes("whole array override was ignored")));

// Numeric schema policy: integers remain integers, curves have six bounded numbers, and opacity clamps.
const rangeWarnings = [];
const rangeOverrides = userConfig.validate(userConfig.normalize({
  schemaVersion: 2,
  appearance: { opacity: 1.4, animation: { presets: { quick: { curve: [0, 0, 0.2, 1, 1, 1] } } } },
  services: { polling: { audio: 1 } },
}, (m) => rangeWarnings.push(m)), publicDefaults, (m) => rangeWarnings.push(m));
const rangeEffective = effectiveFor(rangeOverrides);
assert.equal(rangeEffective.appearance.opacity, 1);
assert.equal(rangeEffective.services.polling.audio, 50);
assert.deepEqual(JSON.parse(JSON.stringify(rangeEffective.appearance.anim.presets.quick.curve)), [0, 0, 0.2, 1, 1, 1]);
assert.ok(rangeWarnings.some((m) => m.includes("clamped")));

// Only explicitly versioned schema v2 files are accepted. Old unversioned
// layouts and schemaVersion 1 are rejected rather than translated.
for (const unsupportedInput of [
  { appearance: { opacity: 0.72 }, controlCenter: { width: 460 } },
  { schemaVersion: 1, appearance: { opacity: 0.72 } },
  { schemaVersion: 3, appearance: { opacity: 0.72 } },
]) {
  const unsupportedWarnings = [];
  const unsupportedOverrides = userConfig.normalize(unsupportedInput, (m) => unsupportedWarnings.push(m));
  assert.deepEqual(JSON.parse(JSON.stringify(unsupportedOverrides)), {});
  assert.equal(unsupportedWarnings.length, 1);
  assert.match(unsupportedWarnings[0], /schemaVersion must be 2/);
}

// A missing file is represented by null and means no overrides.
const missingFileWarnings = [];
assert.deepEqual(JSON.parse(JSON.stringify(userConfig.normalize(null, (m) => missingFileWarnings.push(m)))), {});
assert.equal(missingFileWarnings.length, 0);

// An existing empty file is invalid: every actual user.json must declare v2.
const emptyFileWarnings = [];
assert.deepEqual(JSON.parse(JSON.stringify(userConfig.normalize({}, (m) => emptyFileWarnings.push(m)))), {});
assert.equal(emptyFileWarnings.length, 1);
assert.match(emptyFileWarnings[0], /schemaVersion must be 2/);

// Metadata alone is not a configuration file: the explicit version is required.
const metadataOnlyWarnings = [];
assert.deepEqual(JSON.parse(JSON.stringify(userConfig.normalize({ _comment: "no settings" }, (m) => metadataOnlyWarnings.push(m)))), {});
assert.equal(metadataOnlyWarnings.length, 1);
assert.match(metadataOnlyWarnings[0], /schemaVersion must be 2/);

// Version marker is required whenever a file contains settings.
const unversionedWarnings = [];
assert.deepEqual(JSON.parse(JSON.stringify(userConfig.normalize({ appearance: { opacity: 0.8 } }, (m) => unversionedWarnings.push(m)))), {});
assert.equal(unversionedWarnings.length, 1);

// Dynamic device keys are intentionally accepted for the backlight map.
const mapWarnings = [];
const mapOverrides = userConfig.validate({ paths: { monitorBacklights: { "DP-1": "amdgpu_bl1" } } }, publicDefaults, (m) => mapWarnings.push(m));
assert.equal(mapWarnings.length, 0, mapWarnings.join("\n"));
assert.equal(mapOverrides.paths.monitorBacklights["DP-1"], "amdgpu_bl1");

// Parse/load failure contract: malformed JSON or a non-object root is never a candidate snapshot.
assert.equal(userConfig.parse("{").ok, false);
assert.equal(userConfig.parse("[]").ok, false);
assert.equal(userConfig.parse("null").ok, false);
assert.equal(userConfig.parse('{"schemaVersion":2}').ok, true);
const missingWarnings = [];
const missingOverrides = userConfig.validate(userConfig.normalize(null, (m) => missingWarnings.push(m)), publicDefaults, (m) => missingWarnings.push(m));
assert.deepEqual(JSON.parse(JSON.stringify(effectiveFor(missingOverrides))), defaults);
assert.equal(missingWarnings.length, 0);

console.log("user config tests: passed (generated allowlist/default parity, strict schema v2, sparse overrides, domains, merge, validation, ranges, rejected old/future formats, dynamic device maps, parse/reload contract)");
