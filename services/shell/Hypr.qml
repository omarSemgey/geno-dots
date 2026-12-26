pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland

// All Hyprland data derivation lives here. Bar views bind to the precomputed
// lists instead of filtering/mapping Hyprland objects per delegate.
Singleton {
    id: root

    readonly property var toplevels: Hyprland.toplevels
    readonly property var workspaces: Hyprland.workspaces
    readonly property var monitors: Hyprland.monitors

    readonly property var activeToplevel: Hyprland.activeToplevel
    readonly property var focusedWorkspace: Hyprland.focusedWorkspace
    readonly property var focusedMonitor: Hyprland.focusedMonitor

    readonly property int activeWsId: Number(focusedWorkspace?.id) || 1

    readonly property var refreshEvents: ["workspace", "workspacev2", "createworkspace", "createworkspacev2", "destroyworkspace", "destroyworkspacev2", "openwindow", "closewindow", "movewindow", "movewindowv2"]

    Component.onCompleted: refresh()

    function dispatch(request: string): void {
        Hyprland.dispatch(request);
    }

    function monitorFor(screen: var): var {
        return Hyprland.monitorFor(screen);
    }

    function activeWorkspaceId(screen: var): int {
        return screen ? (Hyprland.monitorFor(screen)?.activeWorkspace?.id ?? 0) : 0;
    }

    function visibleWorkspaces(screen: var): var {
        const activeId = root.activeWorkspaceId(screen);
        return Hyprland.workspaces.values.filter(ws => ws.id > 0 && (ws.id <= 10 || ws.id === activeId)).sort((a, b) => a.id - b.id);
    }

    function windowClasses(ws: var): var {
        if (!ws || !ws.toplevels)
            return [];
        return ws.toplevels.values.map(t => t.lastIpcObject?.class || t.wayland?.appId || "").filter(c => c !== "");
    }

    function isOccupied(ws: var): bool {
        return !!ws && (ws.toplevels?.values?.length ?? 0) > 0;
    }

    function appIcon(app: string): string {
        const name = (app ?? "").toLowerCase();

        if (name.includes("zen"))
            return "󰖟";
        if (name.includes("steam"))
            return "󰓓";
        if (name.includes("kitty"))
            return "󰄛";
        if (name.includes("foot"))
            return "󰆍";
        if (name.includes("code") || name.includes("vscode"))
            return "󰨞";
        if (name.includes("discord") || name.includes("vesktop"))
            return "󰙯";
        if (name.includes("dolphin"))
            return "󱢴";
        if (/the[-_\s]?loader/.test(name))
            return "󰇚";
        if (name.includes("telegram"))
            return "";
        if (name.includes("mpv"))
            return "";
        if (name.includes("obsidian"))
            return "󰈙";
        return "󰣆";
    }

    function activateWorkspace(id: int): void {
        const ws = Hyprland.workspaces.values.find(w => w.id === id);
        if (ws)
            ws.activate();
    }

    function cycleWorkspace(screen: var, direction: int): void {
        const list = Hyprland.workspaces.values.filter(ws => ws.id > 0).sort((a, b) => a.id - b.id);
        const current = list.findIndex(ws => ws.id === root.activeWorkspaceId(screen));
        if (current === -1 || list.length === 0)
            return;
        const step = direction < 0 ? -1 : 1;
        list[(current + step + list.length) % list.length].activate();
    }

    function refresh(): void {
        Hyprland.refreshWorkspaces();
        Hyprland.refreshToplevels();
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (root.refreshEvents.includes(event.name))
                root.refresh();
        }
    }

    function getOccupiedWorkspaces(): var {
        const occupied = {};

        for (const ws of workspaces.values) {
            occupied[ws.id] = (ws.lastIpcObject?.windows ?? 0) > 0;
        }
        return occupied;
    }
}
