pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

import "../.."

// Generic omnibox shell. Each mode owns its own data and actions behind the
// OmniboxMode contract; this service only owns shared popup state, the mode
// registry, and the small set of actions every mode can request.
Singleton {
    id: root

    readonly property var cfg: Config

    // Visibility lives in ShellState so panels are mutually exclusive.
    readonly property bool visible: ServiceShellState.isOpen("omnibox")

    // Shared popup state: no per-window query/selection/focus-generation copies.
    readonly property string query: ServicePopupController.query("omnibox")
    readonly property int selectedIndex: ServicePopupController.selected("omnibox")
    readonly property int focusToken: ServicePopupController.token("omnibox")

    property string mode: "apps"
    readonly property string modeQuery: root.query.trim()

    // ---- Mode implementations -------------------------------------------
    ServiceAppMode {
        id: appMode
    }

    ServiceCalculatorMode {
        id: calcMode
    }

    ServiceFilesMode {
        id: filesMode
        icons: ServiceFileIcons
    }

    ServiceDataMode {
        id: dataMode
    }

    ServiceWebMode {
        id: webMode
    }

    ServiceTerminalMode {
        id: terminalMode
    }

    ServiceQrMode {
        id: qrMode
    }

    // ---- Mode registry ---------------------------------------------------
    // QR is appended so the data converter stays immediately before web.
    readonly property var modes: [appMode, calcMode, filesMode, dataMode, webMode, terminalMode, qrMode]
    readonly property var modeOrder: root.modes.map(mode => mode.modeId)
    readonly property var defaultMode: appMode

    function modeById(modeId) {
        for (const mode of root.modes) {
            if (mode.modeId === modeId)
                return mode;
        }
        return root.defaultMode;
    }

    function metadataFor(modeId) {
        return root.modeById(modeId).metadata;
    }

    readonly property var activeMode: root.modeById(root.mode)
    readonly property var modeMeta: root.activeMode.metadata
    readonly property bool compactMode: root.activeMode.compact
    readonly property var visibleEntries: root.activeMode.entries ?? []
    readonly property bool noResults: root.visibleEntries.length === 0

    // The window keeps the last opened layout during the close animation. Its
    // old local `layoutMode` snapshot now lives here with the rest of the state.
    property string layoutModeId: "apps"
    readonly property bool layoutCompact: root.modeById(root.layoutModeId).compact

    property bool serviceReady: false

    Component.onCompleted: {
        root.serviceReady = true;
        root.refreshMode();
        appMode.ensureLoaded();
    }

    Connections {
        target: DesktopEntries
        function onApplicationsChanged() {
            if (!root.serviceReady)
                return;
            appMode.reload();
        }
    }

    Connections {
        target: ServiceExternalApps
        function requested(reason) {
            if (reason === "launch")
                root.close();
        }
    }

    Connections {
        target: webMode

        function onImageSearchStarted() {
            root.close();
        }

        function onImageSearchFinished(url) {
            ServiceExternalApps.openUrl(url, root.cfg.omnibox.browserCommand);
        }
    }

    Connections {
        target: ServiceQr

        function onActionFinished() {
            root.close();
        }
    }

    function show() {
        appMode.ensureLoaded();
        root.layoutModeId = root.mode;
        ServiceShellState.show("omnibox");
        ServicePopupController.requestFocus("omnibox");
    }

    function close() {
        ServiceShellState.close("omnibox");
        ServicePopupController.reset("omnibox");
        root.setMode(root.defaultMode.modeId);
        ServicePopupController.clamp("omnibox", root.visibleEntries.length);
    }

    function toggle() {
        if (root.visible)
            root.close();
        else
            root.show();
    }

    function setMode(next) {
        const target = root.modeById(next);
        if (!target || target.modeId === root.mode)
            return;
        ServicePopupController.reset("omnibox");
        root.mode = target.modeId;
        if (root.visible)
            root.layoutModeId = root.mode;
        root.refreshMode();
        ServicePopupController.clamp("omnibox", root.visibleEntries.length);
    }

    function cycleMode(backward) {
        const ids = root.modeOrder;
        const delta = backward ? -1 : 1;
        const index = ids.indexOf(root.mode);
        root.setMode(ids[(index + delta + ids.length) % ids.length]);
    }

    function reverseSearchClipboard() {
        webMode.reverseSearchClipboard();
    }

    function copyText(text) {
        copyProc.exec(["wl-copy", String(text ?? "")]);
    }

    function scanClipboardQr() {
        ServiceQr.scanClipboard();
    }

    function refreshMode() {
        // Push the query synchronously: onQueryChanged can run before lazy
        // bindings re-evaluate, which would leave a mode searching stale text.
        const query = root.query.trim();
        for (const mode of root.modes) {
            mode.query = query;
            mode.active = mode.modeId === root.mode;
            mode.refresh();
        }
    }

    function launch(entry) {
        if (!entry) {
            if (root.activeMode.activate(root.modeQuery))
                root.close();
            return;
        }
        if (entry.qrAction === "scanClipboard") {
            ServiceQr.scanClipboard();
            return;
        }
        if (entry.qrPrimary) {
            ServiceQr.primaryAction();
            return;
        }
        if (entry.copyText) {
            copyProc.exec(["wl-copy", String(entry.copyText)]);
            root.close();
            return;
        }
        if (entry.openPath) {
            ServiceExternalApps.openPath(String(entry.openPath));
            root.close();
            return;
        }
        if (!entry.command || entry.command.length === 0)
            return;
        root.activeMode.launched(entry);
        ServiceExternalApps.launch({
            command: entry.command,
            terminal: !!entry.runInTerminal,
            terminalCommand: root.cfg.omnibox.terminalCommand,
            workingDirectory: entry.workingDirectory ?? ""
        });
        root.close();
    }

    onQueryChanged: {
        if (root.serviceReady)
            root.refreshMode();
    }

    onVisibleEntriesChanged: ServicePopupController.clamp("omnibox", root.visibleEntries.length)

    Process {
        id: copyProc
    }

    IpcHandler {
        target: "omnibox"

        function toggle() {
            root.toggle();
        }
    }
}
