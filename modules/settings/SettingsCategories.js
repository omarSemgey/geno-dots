.pragma library

// Layout of the Settings panel: sidebar rows, each with tabs.
// A setting belongs to the tab with the longest matching path prefix. `also` shows it in a second place too.
// `parent` nests a row under the row with that title. `strip` drops leading parts of names the page already says.

function tab(title, match, also, strip) {
    return { title: title, match: match, also: also || [], strip: strip || [] };
}

var pages = [
    { group: "Look", title: "Theme", tabs: [tab("", ["appearance.colors", "appearance.fontFamily", "appearance.materialIconFont", "appearance.opacity", "appearance.transparency", "appearance.stateOpacity"], [], ["Colors"])] },
    { group: "Look", title: "Text", tabs: [tab("", ["appearance.typography"], [], ["Typography"])] },
    { group: "Look", title: "Shape and spacing", tabs: [tab("", ["appearance.radius", "appearance.spacing", "appearance.border"])] },
    { group: "Look", title: "Animations", tabs: [tab("", ["appearance.animation"], [], ["Animation"])] },

    { group: "Shell", title: "Popups", tabs: [
        tab("Shared", ["ui.popup", "ui.window"], [], ["Popup"]),
        tab("Omnibox", ["modules.omnibox", "ui.window.omniboxWidth"], [], ["Omnibox", "Window"]),
        tab("Clipboard", ["modules.clipboard"], ["paths.clipboardCacheDir"], ["Clipboard"]),
        tab("Emojis", ["modules.emojies"], [], ["Emojis"]),
        tab("Translator", ["modules.translator"], [], ["Translator"]),
        tab("Keybind viewer", ["modules.keybinds"], ["paths.keybindsConfig"], ["Keybinds"]),
        tab("Systemd", ["modules.systemd"], [], ["Systemd"]),
        tab("Audio mixer", ["modules.audioMixer"], [], ["Audio mixer"]),
        tab("Power menu", ["modules.powermenu"], [], ["Power menu"])
    ] },

    { group: "Shell", title: "Modules", tabs: [] },
    { group: "Shell", parent: "Modules", title: "Music", tabs: [
        tab("Shared", ["modules.musicPlayer"], [], ["Music player"]),
        tab("Music player", ["modules.musicPlayer.listOrder", "modules.musicPlayer.sortDirection", "modules.musicPlayer.searchHeight", "modules.musicPlayer.searchRadius", "modules.musicPlayer.rowHeight", "modules.musicPlayer.listWidthRatio", "modules.musicPlayer.listMaxWidth", "modules.musicPlayer.listSpacing", "modules.musicPlayer.listRowHeight", "modules.musicPlayer.listRowRadius", "modules.musicPlayer.topRadius"], ["paths.musicDir"], ["Music player"]),
        tab("Now playing", ["modules.musicPlayer.ambientGlowOpacity", "modules.musicPlayer.artRadius", "modules.musicPlayer.controlSize", "modules.musicPlayer.idleTimeoutMs", "modules.musicPlayer.seekStepMs", "modules.musicPlayer.volumeStep"], [], ["Music player"])
    ] },
    { group: "Shell", parent: "Modules", title: "Wallpaper selector", tabs: [tab("", ["modules.wallpaperSelector"], ["paths.wallpapersDir"], ["Wallpaper selector"])] },
    { group: "Shell", parent: "Modules", title: "Screen recorder", tabs: [tab("", ["modules.screenRecorder"], ["paths.recordingsDir"], ["Screen recorder"])] },

    { group: "Shell", title: "Bar", tabs: [
        tab("Shared", ["bar"], [], ["Bar"]),
        tab("Clock", ["bar.clock"], [], ["Clock"]),
        tab("Workspaces", ["bar.workspaces"], [], ["Workspaces"]),
        tab("Battery", ["bar.battery"], [], ["Battery"]),
        tab("Media player", ["bar.mediaPlayer"], [], ["Media player"]),
        tab("Network", ["bar.popup.networkWidth", "ui.panel.networkWidth"], [], ["Popup", "Panel"]),
        tab("KDE Connect", ["modules.kdeconnect"], [], ["KDE Connect"]),
        tab("Dropdown panels", ["ui.panel", "bar.popup"], [], ["Panel", "Popup"])
    ] },

    { group: "Shell", title: "Control center", tabs: [
        tab("Shared", ["ui.controlCenter"], [], ["Control center"]),
        tab("Profile and header", ["ui.controlCenter.profileName", "ui.controlCenter.profileQuote", "ui.controlCenter.headerAvatarLarge", "ui.controlCenter.headerTimeSize", "ui.controlCenter.headerDateSize"], ["paths.profileImage"], ["Control center"]),
        tab("Toggles", ["ui.controlCenter.toggleSize", "ui.controlCenter.sleepButtonSize"], [], ["Control center"]),
        tab("Media", ["ui.controlCenter.mediaArtSize"], [], ["Control center"]),
        tab("Menus", ["ui.controlCenter.menuSpacing", "ui.controlCenter.menuOptionHeight", "ui.controlCenter.menuMarginH", "ui.controlCenter.menuMarginV", "ui.controlCenter.menuRowMarginH"], [], ["Control center"])
    ] },

    { group: "Shell", title: "OSDs", tabs: [
        tab("Shared", ["ui.osd", "modules.osd"], [], ["OSD"]),
        tab("Volume", ["ui.osd.volumeMax", "modules.osd.volumeTimeoutMs", "modules.osd.volumeStep"], [], ["OSD"]),
        tab("Brightness", ["ui.osd.brightnessMax", "modules.osd.brightnessTimeoutMs", "modules.osd.brightnessStep"], ["paths.monitorBacklights"], ["OSD"]),
        tab("Microphone", ["modules.osd.micTimeoutMs"], [], ["OSD"]),
        tab("Keyboard", ["ui.osd.keyboard", "modules.osd.keyboardTimeoutMs"], [], ["OSD"]),
        tab("Media", ["modules.osd.playerctlTimeoutMs"], [], ["OSD"]),
        tab("Translator", ["modules.osd.translatorTimeoutMs"], [], ["OSD"]),
        tab("Screen recorder", ["modules.osd.screenRecorderTimeoutMs"], [], ["OSD"])
    ] },

    { group: "Shell", title: "Notifications", tabs: [
        tab("Shared", ["notifications"]),
        tab("Sounds", [], ["paths.notifDefaultSound", "paths.notifInternetOnSound", "paths.notifInternetOffSound"])
    ] },

    { group: "System", title: "Files and folders", tabs: [tab("", ["paths"])] },
    { group: "System", title: "Refresh intervals", tabs: [tab("", ["services"], [], ["Polling"])] }
];

function covers(prefix, path) {
    return path === prefix || path.startsWith(prefix + ".");
}

// The one tab a setting belongs to.
function home(path) {
    let best = null;
    let length = -1;
    for (const page of pages)
        for (const t of page.tabs)
            for (const m of t.match)
                if (m.length > length && covers(m, path)) {
                    best = { page: page, tab: t };
                    length = m.length;
                }
    return best;
}

function shows(t, path) {
    return t.also.some(m => covers(m, path)) || home(path)?.tab === t;
}
