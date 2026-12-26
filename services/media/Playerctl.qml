pragma Singleton

import Quickshell
import QtQuick

import "../.."

Singleton {
    id: root

    signal osdRequested

    readonly property var source: ServicePlayers
    readonly property bool ready: source.ready
    readonly property string title: source.title
    readonly property string artist: source.artist
    readonly property string artUrl: source.artUrl
    readonly property string status: source.status
    readonly property bool playing: source.isPlaying

    property double armedUntil: 0
    readonly property int armWindow: 3000

    function update() {
        source.updateStatus();
    }

    function noteChange() {
        if (Date.now() < armedUntil)
            osdRequested();
    }

    Connections {
        target: root.source

        function onUserAction() {
            root.armedUntil = Date.now() + root.armWindow;
            root.osdRequested();
        }

        function onTitleChanged() {
            root.noteChange();
        }
        function onStatusChanged() {
            root.noteChange();
        }
        function onArtUrlChanged() {
            root.noteChange();
        }
    }
}
