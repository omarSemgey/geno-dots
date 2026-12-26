pragma Singleton

import Quickshell
import "../.."

// All "run this program / system command" calls live here.
// Views call a named function and never build a command array themselves.
Singleton {
    id: root

    signal requested(string reason)

    // Runs a one-shot ZLE hook in a temporary ZDOTDIR. The user's real .zshrc
    // is sourced first, so Starship and every other prompt hook stay active;
    // the command is then pushed into ZLE as typed input and accepted with a
    // synthetic Return. compinit is pointed at the user's existing dump so a
    // fresh ZDOTDIR never rebuilds completions. Cleanup lives in a zshexit
    // hook because kitty --single-instance hands the window off and this
    // shell returns at once.
    readonly property string terminalScript: ["command_text=$1", "shift", "tmp=$(mktemp -d) || exit 1", "cat > \"$tmp/.zshrc\" <<'QS_ZSHRC'", ': "${KITTY_WINDOW_ID:=qs-omnibox}"', 'export _ZSH_FASTFETCH_RUN="$KITTY_WINDOW_ID"', "compinit() {", "  unfunction compinit", "  autoload -Uz compinit", '  compinit -C -d "$HOME/.zcompdump"', "}", 'source "$HOME/.zshrc"', "autoload -Uz add-zsh-hook", "qs-omnibox-cleanup() {", '  rm -rf "$QS_OMNIBOX_TMP"', "}", "add-zsh-hook zshexit qs-omnibox-cleanup", "autoload -Uz add-zle-hook-widget", "qs-omnibox-first-line() {", '  [[ -n "$QS_OMNIBOX_DONE" ]] && return 0', "  typeset -g QS_OMNIBOX_DONE=1", "  add-zle-hook-widget -d zle-line-init qs-omnibox-first-line", "  zle -U -- \"$QS_OMNIBOX_COMMAND\"$'\\C-m'", "}", "add-zle-hook-widget zle-line-init qs-omnibox-first-line", "QS_ZSHRC", "integration=${KITTY_SHELL_INTEGRATION:-enabled no-rc}", "\"$@\" env ZDOTDIR=\"$tmp\" QS_OMNIBOX_COMMAND=\"$command_text\" QS_OMNIBOX_TMP=\"$tmp\" KITTY_SHELL_INTEGRATION=\"$integration\" zsh"].join("\n")

    function run(command, reason) {
        if (!command || command.length === 0)
            return;
        Quickshell.execDetached(command);
        root.requested(reason ?? "");
    }

    function shellQuote(value) {
        return "'" + String(value).replace(/'/g, "'\\''") + "'";
    }

    // Accept the same shell-style command strings user.json uses, including
    // quoted arguments like -P 'Default User', while keeping array configs.
    function parseCommand(value) {
        if (Array.isArray(value))
            return value.map(item => String(item));
        const text = String(value ?? "").trim();
        if (text.length === 0)
            return [];

        const args = [];
        let current = "";
        let started = false;
        let quote = "";
        let escaped = false;
        for (const ch of text) {
            if (escaped) {
                current += ch;
                escaped = false;
                started = true;
                continue;
            }
            if (ch === "\\" && quote !== "'") {
                escaped = true;
                started = true;
                continue;
            }
            if (quote.length > 0) {
                if (ch === quote)
                    quote = "";
                else
                    current += ch;
                started = true;
                continue;
            }
            if (ch === "'" || ch === '"') {
                quote = ch;
                started = true;
                continue;
            }
            if (/\s/.test(ch)) {
                if (started) {
                    args.push(current);
                    current = "";
                    started = false;
                }
                continue;
            }
            current += ch;
            started = true;
        }
        if (started)
            args.push(current);
        return args;
    }

    function luaQuote(value) {
        return '"' + String(value).replace(/\\/g, "\\\\").replace(/"/g, '\\"').replace(/\n/g, "\\n").replace(/\r/g, "\\r").replace(/\t/g, "\\t") + '"';
    }

    // Hyprland 0.55 evaluates dispatch strings as Lua. Return a selector that
    // can be dropped straight into the exec rule table.
    function workspaceSelector(workspace) {
        if (typeof workspace === "number")
            return String(workspace);
        if (typeof workspace === "string")
            return /^\d+$/.test(workspace) ? workspace : root.luaQuote(workspace);

        const id = Number(workspace?.id) || 0;
        if (id > 0)
            return String(id);
        if (workspace?.name)
            return root.luaQuote(workspace.name);
        if (id < 0)
            return root.luaQuote("special");
        return String(ServiceHypr.activeWsId);
    }

    function openNetworkSettings() {
        root.run(["nm-connection-editor"], "network-settings");
    }

    function openBluetoothSettings() {
        root.run(["blueman-manager"], "bluetooth-settings");
    }

    function openKdeConnectSettings() {
        root.run(["kdeconnect-settings"], "kdeconnect-settings");
    }

    function switchKeyboardLayout() {
        root.run(["keyboard-switch"], "keyboard-switch");
    }

    function lockSession() {
        root.run(["loginctl", "lock-session"], "lock-session");
    }

    function openPath(path) {
        root.run(["xdg-open", path], "open-path");
    }

    function openUrl(url, command) {
        const args = root.parseCommand(command);
        if (args.length === 0)
            return false;
        root.run(args.concat([String(url)]), "browser");
        return true;
    }

    function runTerminalCommand(command, launcherCommand) {
        const text = String(command ?? "").trim();
        const launcher = root.parseCommand(launcherCommand);
        if (text.length === 0 || launcher.length === 0)
            return false;

        const home = Quickshell.env("HOME") ?? "";
        if (home.length > 0 && /kitty/.test(launcher[0]))
            launcher.push("--directory", home);

        root.run(["bash", "-c", root.terminalScript, "qs-terminal", text].concat(launcher), "terminal");
        return true;
    }

    function launch(entry) {
        if (!entry.command || entry.command.length === 0)
            return;
        const command = entry.terminal && entry.terminalCommand ? [...entry.terminalCommand, ...entry.command] : entry.command;
        // Dispatch through Hyprland with an explicit workspace rule. The rule
        // is captured at activation time so closing the omnibox cannot move a
        // slow-starting app to whatever workspace receives focus afterwards.
        const commandString = command.map(root.shellQuote).join(" ");
        const payload = entry.workingDirectory ? "cd " + root.shellQuote(entry.workingDirectory) + " && exec " + commandString : commandString;
        const workspace = root.workspaceSelector(entry.workspace ?? ServiceHypr.focusedWorkspace);
        ServiceHypr.dispatch("hl.dsp.exec_cmd(" + root.luaQuote(payload) + ", {workspace = " + workspace + "})");
        root.requested("launch");
    }

    function runShortcut(key) {
        root.run(["run-shortcut", key], "shortcut");
    }

    function applyWallpaper(path, index) {
        root.run(["change-wallpaper", path, String(index)], "wallpaper");
    }

    function notify(title, body, urgency, icon, sound) {
        const args = ["notify-send", "-u", urgency ?? "normal", "-a", "Quickshell"];
        if (icon)
            args.push("-i", icon);
        if (sound)
            args.push("-h", "string:sound-file:" + sound);
        args.push(title, body);
        root.run(args, "notify");
    }
}
