pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import "../.."

// The single active-backend adapter: MPRIS players and the internal mpv engine
// look like one playlist/transport to PlayerView. Created and subscribed at
// shell startup because PlayerView binds to it from the very first frame.
Singleton {
    id: root

    property bool visible: false
    property string screenName: ""

    // Bumped by the startup subscriptions so fromMusic is always re-resolved
    // when the winning backend changes.
    property int generation: 0

    function refresh() {
        root.generation++;
    }

    function show(name) {
        root.screenName = name || ServiceScreens.screenUnderCursor()?.name || "";
        ServiceScreens.moveCursorToScreen(root.screenName);
        root.visible = true;
        root.refresh();
        // Resolve the active player's mixer stream before the volume row first
        // renders; the pid lookup bumps streamRevision when it lands.
        ServiceAudio.refreshApps();
        ServiceAudio.lookupMprisPid();
    }
    function hide() {
        root.visible = false;
    }
    function toggle() {
        if (root.visible)
            root.hide();
        else
            root.show("");
    }

    readonly property var p: ServicePlayers
    readonly property var music: ServiceMusic

    function decodeFileUrl(url) {
        if (!url || !url.startsWith("file://"))
            return "";
        try {
            return decodeURIComponent(url.slice(7));
        } catch (e) {
            return url.slice(7);
        }
    }

    readonly property string mprisUrl: p.mpris && p.mpris.metadata ? (p.mpris.metadata["xesam:url"] || "") : ""
    readonly property string mprisPath: mprisUrl.startsWith("file://") ? root.decodeFileUrl(mprisUrl) : (mprisUrl.startsWith("/") ? mprisUrl : "")

    readonly property bool fromMusic: {
        const g = root.generation;
        return music.hasTrack && music.engine && ((p.mpris && p.mpris.dbusName) || "").includes("mpv") && root.mprisPath.length > 0 && (root.mprisPath === (music.current ? music.current.path : "") || (music.byPath[root.mprisPath] !== undefined && (!p.title || p.title === music.title)));
    }

    readonly property bool hasTrack: p.hasMedia
    readonly property string title: fromMusic ? music.title : p.title
    readonly property string artist: fromMusic ? music.artist : p.artist

    // An external MPRIS player can report a file that is already in the local
    // library. Use that library entry's cover instead of the huge data: URI
    // MPRIS exposes, so the cover accent comes from the same source as the
    // music player instead of falling back to the theme color.
    readonly property var libraryTrack: {
        const path = root.mprisPath;
        if (path.length > 0 && music.byPath[path] !== undefined)
            return music.tracks[music.byPath[path]] || null;
        return null;
    }

    readonly property string art: fromMusic ? music.cover : (root.libraryTrack ? String(root.libraryTrack.cover ?? "") : p.artUrl)
    readonly property string cover: art
    readonly property bool playing: fromMusic ? music.playing : p.isPlaying
    // The internal mpv engine already reports exact time-pos/duration over its
    // IPC socket. External players use ServicePlayers' MPRIS-backed clock.
    readonly property real position: fromMusic ? music.position : p.position * 1000
    readonly property real duration: fromMusic ? music.duration : p.length * 1000
    readonly property string nextTitle: fromMusic ? music.nextTitle : ""
    readonly property bool canShuffle: false
    readonly property bool shuffle: false
    readonly property bool canList: false
    readonly property bool canRepeat: false
    readonly property bool repeat: false
    readonly property var listTracks: []
    readonly property int listIndex: -1
    readonly property string emptyText: "Nothing is playing"

    readonly property color artAccent: ServiceArtAccent.accentFor(art, title, Config.colors.primary ?? Config.palette.accent)
    readonly property color accent: fromMusic ? music.accent : artAccent

    function togglePlayback() {
        if (fromMusic)
            music.togglePlayback();
        else
            p.togglePlaying();
    }
    function next() {
        p.next();
    }
    function prev() {
        p.previous();
    }
    function seek(ms) {
        if (fromMusic)
            music.seek(ms);
        else
            p.seek(ms);
    }
    readonly property int _audioRevision: ServiceAudio.streamRevision
    readonly property var appRow: {
        const rev = _audioRevision;
        return ServiceAudio.mediaRowForPlayer(p.mpris);
    }
    property int _lastVolumeLevel: -1
    readonly property int volumeLevel: {
        const level = appRow ? Math.round(Number(appRow.volume ?? 0)) : -1;
        if (level >= 0)
            return level;
        return root.hasTrack ? root._lastVolumeLevel : -1;
    }
    readonly property bool hasVolume: volumeLevel >= 0

    onAppRowChanged: {
        if (appRow && Number(appRow.volume ?? -1) >= 0)
            root._lastVolumeLevel = Math.round(Number(appRow.volume ?? 0));
    }
    onHasTrackChanged: if (!hasTrack)
        root._lastVolumeLevel = -1

    function nudgeVolume(delta) {
        // Both internal mpv and external MPRIS players are stepped through
        // the mixer's per-app sink-input path, never through the default sink.
        if (delta === 0)
            return;
        ServiceAudio.stepMediaVolume(delta > 0 ? 1 : -1);
    }

    function setVolumeLevel(percent, live) {
        ServiceAudio.setMediaVolume(percent, live);
    }
    function toggleShuffle() {
    }
    function playTrack(i) {
    }
    function toggleRepeat() {
    }

    Connections {
        target: ServicePlayers
        function onMprisChanged() {
            root.refresh();
            ServiceAudio.lookupMprisPid();
        }
        function onTitleChanged() {
            root.refresh();
        }
    }

    Connections {
        target: ServiceMusic
        function onCurrentChanged() {
            root.refresh();
        }
        function onEngineChanged() {
            root.refresh();
        }
    }

    IpcHandler {
        target: "nowplaying"

        function toggle(): void {
            root.toggle();
        }
        function show(screen: string): void {
            root.show(screen);
        }
        function hide(): void {
            root.hide();
        }
    }
}
