import QtQuick

import "../.."

// Direct-action terminal mode. Enter runs the typed command in a fresh kitty
// window; the launcher command is user-configurable in user.json.
ServiceOmniboxMode {
    id: root

    modeId: "terminal"
    icon: ""
    placeholder: "Run a command in the terminal..."
    compact: true

    readonly property var cfg: Config

    function activate(query) {
        return ServiceExternalApps.runTerminalCommand(query, root.cfg.omnibox.terminalLauncherCommand);
    }
}
