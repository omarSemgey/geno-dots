pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

// Owns the cava process and turns its 96-bar/60Hz stream into a throttled,
// peak-preserving snapshot. Views only read `bars` and acquire/release.
Singleton {
    id: root

    property int users: 0
    property var bars: []
    readonly property string conf: Qt.resolvedUrl("../../modules/MusicPlayer/cava.conf").toString().replace("file://", "")

    // Publish every third cava frame (~20Hz instead of 60Hz).
    readonly property int publishEveryNthFrame: 3

    property var pending: []
    property int frames: 0

    function acquire() {
        root.users++;
    }
    function release() {
        root.users = Math.max(0, root.users - 1);
    }

    function aggregate(values) {
        if (root.pending.length !== values.length)
            root.pending = values.slice();
        else {
            for (let i = 0; i < values.length; i++)
                if (values[i] > root.pending[i])
                    root.pending[i] = values[i];
        }

        root.frames++;
        if (root.frames < root.publishEveryNthFrame)
            return;
        root.frames = 0;
        root.bars = root.pending;
        root.pending = [];
    }

    Process {
        running: root.users > 0
        command: ["cava", "-p", root.conf]
        stdout: SplitParser {
            onRead: line => {
                const p = line.split(";");
                if (p.length > 1)
                    root.aggregate(p.slice(0, 96).map(Number));
            }
        }
        onRunningChanged: {
            if (!running) {
                root.bars = [];
                root.pending = [];
                root.frames = 0;
            }
        }
    }
}
