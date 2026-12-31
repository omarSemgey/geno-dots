pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

import "../.."

// Owns the settings panel: reads config/user.schema.json for the list of options and writes sparse overrides to config/user.json.
// Config already watches user.json, so changes apply without a restart.
Singleton {
    id: root

    readonly property bool visible: ServiceShellState.isOpen("settings")
    property var targetScreen: ServiceScreens.focusedScreen
    readonly property string configDir: `${Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config"}/quickshell/config`

    property var data: null
    property string originalText: ""
    property bool backedUp: false
    property string error: ""
    property var fields: []

    function show() {
        root.targetScreen = ServiceScreens.focusedScreen;
        userFile.reload();
        ServiceShellState.show("settings");
    }

    function close() {
        ServiceShellState.close("settings");
    }

    function toggle() {
        if (root.visible)
            root.close();
        else
            root.show();
    }

    // While a file dialog is open the panel hides, so the dialog isn't covered.
    property bool picking: false
    property var pickField: null
    readonly property var folderSettings: ["paths.recordingsDir", "paths.clipboardCacheDir", "paths.musicDir", "paths.wallpapersDir"]
    readonly property var fileSettings: ["paths.profileImage", "paths.keybindsConfig", "paths.notifDefaultSound", "paths.notifInternetOnSound", "paths.notifInternetOffSound"]

    function pickKind(field) {
        const path = field.path.join(".");
        return root.folderSettings.includes(path) ? "folder" : root.fileSettings.includes(path) ? "file" : "";
    }

    function browse(field, current) {
        if (picker.running || !root.data)
            return;
        const home = Quickshell.env("HOME");
        const start = current.replace(/^~/, home).replace("$XDG_CONFIG_HOME", Quickshell.env("XDG_CONFIG_HOME") || `${home}/.config`);
        const script = 'if command -v kdialog >/dev/null; then if [ "$1" = folder ]; then exec kdialog --getexistingdirectory "$2"; else exec kdialog --getopenfilename "$2"; fi; elif command -v zenity >/dev/null; then if [ "$1" = folder ]; then exec zenity --file-selection --directory --filename="$2/"; else exec zenity --file-selection --filename="$2"; fi; else exit 127; fi';
        root.pickField = field;
        root.picking = true;
        picker.exec(["sh", "-c", script, "sh", root.pickKind(field), start]);
    }

    Process {
        id: picker

        // A cancelled dialog prints nothing.
        stdout: StdioCollector {
            onStreamFinished: {
                const chosen = text.replace(/\n$/, "");
                if (chosen !== "")
                    root.set(root.pickField, chosen);
            }
        }

        onExited: code => {
            root.picking = false;
            if (code === 127)
                root.error = "Install kdialog or zenity to browse for files";
        }
    }

    function loadSchema(text) {
        const list = [];
        const walk = (node, path) => {
            if (node.properties) {
                for (const key in node.properties) {
                    if (path.length > 0 || (key !== "$schema" && key !== "schemaVersion" && key[0] !== "_"))
                        walk(node.properties[key], path.concat(key));
                }
            } else if (path.length > 1) {
                list.push({ path: path, section: path[0], name: path.slice(1).join("."), type: node.type, options: node.enum ?? null, def: node.default ?? (node.type === "object" ? {} : ""), min: node.minimum, max: node.maximum, description: node.description ?? "" });
            }
        };
        try {
            walk(JSON.parse(text), []);
        } catch (e) {
            root.error = `user.schema.json is invalid: ${e.message}`;
        }
        root.fields = list;
    }

    function loadUser(text) {
        try {
            const parsed = JSON.parse(text);
            if (parsed?.schemaVersion !== 2)
                throw new Error("schemaVersion must be 2");
            root.data = parsed;
            root.originalText = text;
            root.error = "";
        } catch (e) {
            // Never overwrite a file we couldn't read correctly.
            root.data = null;
            root.error = `user.json can't be edited here: ${e.message}`;
        }
    }

    // `data` is passed in so bindings re-evaluate when it changes.
    function override(field, data) {
        let node = data;
        for (const key of field.path)
            node = node?.[key];
        return node;
    }

    function parseInput(field, text) {
        if (field.type === "string")
            return { ok: true, value: text };
        if (field.type === "integer" || field.type === "number") {
            const value = Number(text);
            if (text.trim() === "" || !Number.isFinite(value))
                return { ok: false, error: "Enter a number" };
            if (field.type === "integer" && !Number.isInteger(value))
                return { ok: false, error: "Whole numbers only" };
            if (value < (field.min ?? -Infinity) || value > (field.max ?? Infinity))
                return { ok: false, error: `Allowed range: ${field.min} to ${field.max}` };
            return { ok: true, value: value };
        }
        try {
            const value = JSON.parse(text);
            const isList = Array.isArray(value);
            if (field.type === "array" ? !isList : (isList || value === null || typeof value !== "object"))
                return { ok: false, error: field.type === "array" ? "Enter a JSON list" : "Enter a JSON object" };
            const itemType = field.type === "object" ? "string" : typeof field.def[0];
            if (itemType !== "undefined" && Object.values(value).some(v => typeof v !== itemType))
                return { ok: false, error: `Every item must be a ${itemType}` };
            return { ok: true, value: value };
        } catch (e) {
            return { ok: false, error: "Invalid JSON" };
        }
    }

    // Passing undefined removes the override, so the default applies again.
    function set(field, value) {
        if (!root.data)
            return;
        const next = JSON.parse(JSON.stringify(root.data));
        const chain = [next];
        for (const key of field.path.slice(0, -1)) {
            const parent = chain[chain.length - 1];
            if (!parent[key])
                parent[key] = {};
            chain.push(parent[key]);
        }
        const leaf = field.path[field.path.length - 1];
        if (value === undefined) {
            delete chain[chain.length - 1][leaf];
            for (let i = chain.length - 1; i > 0 && Object.keys(chain[i]).length === 0; i--)
                delete chain[i - 1][field.path[i - 1]];
        } else {
            chain[chain.length - 1][leaf] = value;
        }
        // One backup of the file as it was before this session's first edit.
        if (!root.backedUp && root.originalText !== "") {
            backupFile.setText(root.originalText);
            root.backedUp = true;
        }
        root.data = next;
        userFile.setText(JSON.stringify(next, null, 2) + "\n");
    }

    FileView {
        path: `${root.configDir}/user.schema.json`
        onLoaded: root.loadSchema(text())
    }

    FileView {
        id: userFile
        path: `${root.configDir}/user.json`
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.loadUser(text())
        onLoadFailed: err => {
            if (err === FileViewError.FileNotFound)
                root.loadUser('{"schemaVersion": 2}');
            else
                root.error = "Could not read user.json";
        }
        onSaveFailed: err => root.error = `Could not save user.json: ${FileViewError.toString(err)}`
    }

    FileView {
        id: backupFile
        path: `${root.configDir}/user.json.bak`
        preload: false
    }

    IpcHandler {
        target: "settings"

        function toggle() {
            root.toggle();
        }
        function open() {
            root.show();
        }
        function close() {
            root.close();
        }
    }
}
