pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import "../.."

ColumnLayout {
    id: root
    property string path
    property color accent
    property string status: ""
    property real duration: 0
    property var found: []
    property string phase: "idle"
    property bool saved: false
    readonly property var hints: ({
            idle: ["\uDB80\uDF49", "Search for lyrics", "Type an artist and title, then press Enter."],
            searching: ["\uDB81\uDF72", "Searching", "Looking through LRCLIB."],
            none: ["\uDB81\uDF5B", "No results found", "Try only the song title, or add your own lyrics."],
            failed: ["\uDB81\uDF5B", "Search failed", "Check the connection, then search again."]
        })
    property string tab: "search"
    readonly property bool manual: tab === "manual"
    readonly property real offset: ServiceLyrics.offsets[path] || 0
    property string unit: "s"
    signal done

    spacing: Appearance.space.normal

    function run(args) {
        if (tool.running)
            return;
        status = "";
        tool.command = ["music-tool"].concat(args);
        tool.running = true;
    }

    function searchOnline() {
        const q = query.text.trim();
        if (!q) {
            phase = "idle";
            return;
        }
        status = "";
        found = [];
        phase = "searching";
        const xhr = new XMLHttpRequest();
        xhr.onreadystatechange = () => {
            if (xhr.readyState !== XMLHttpRequest.DONE || !root)
                return;
            let list = [];
            try {
                list = JSON.parse(xhr.responseText).filter(r => r.syncedLyrics || r.plainLyrics);
            } catch (e) {
                root.phase = "failed";
                return;
            }
            root.found = list;
            root.phase = list.length ? "done" : "none";
        };
        xhr.open("GET", "https://lrclib.net/api/search?q=" + encodeURIComponent(q));
        xhr.send();
    }

    // A pick that is clearly longer or shorter than this file (slowed, sped up) gets its timestamps scaled.
    function use(r) {
        let text = r.syncedLyrics || r.plainLyrics;
        const ratio = duration > 0 && r.duration > 0 ? duration / r.duration : 1;
        if (r.syncedLyrics && Math.abs(ratio - 1) > 0.05 && ratio > 0.65 && ratio < 1.5)
            text = text.replace(/\[(\d+):(\d+(?:\.\d+)?)\]/g, (all, m, s) => {
                const t = (Number(m) * 60 + Number(s)) * ratio;
                return "[" + Math.floor(t / 60) + ":" + (t % 60).toFixed(2).padStart(5, "0") + "]";
            });
        run(["lyrics-set", path, text]);
    }

    function shift(direction) {
        const n = Number(amount.text.trim().replace(",", "."));
        if (!(n > 0)) {
            status = "Type a number above zero first.";
            return;
        }
        run(["offset", path, String(offset + direction * (unit === "ms" ? n / 1000 : n))]);
    }

    // Converts the typed step so switching units never changes its meaning.
    function setUnit(next) {
        const n = Number(amount.text.trim().replace(",", "."));
        if (next !== unit && n > 0)
            amount.text = String(Number((next === "ms" ? n * 1000 : n / 1000).toFixed(3)));
        unit = next;
    }

    function clock(s) {
        return Math.floor(s / 60) + ":" + ("0" + Math.floor(s % 60)).slice(-2);
    }

    Component.onCompleted: run(["read", path])

    Process {
        id: tool
        stdout: StdioCollector {
            onStreamFinished: {
                let reply;
                try {
                    reply = JSON.parse(text);
                } catch (e) {
                    root.status = "music-tool did not answer. Is it installed?";
                    return;
                }
                if (reply.error) {
                    root.status = reply.error;
                    return;
                }
                if (reply.offset !== undefined) {
                    ServiceLyrics.loadOffsets();
                    return;
                }
                if (reply.tags) {
                    root.duration = reply.duration;
                    root.saved = reply.lrc;
                    const artist = reply.tags.artist;
                    query.text = ((artist ? artist + " " : "") + (reply.tags.title || reply.name)).trim();
                    query.forceActiveFocus();
                    root.searchOnline();
                    return;
                }
                ServiceLyrics.reload();
                root.done();
            }
        }
    }

    RowLayout {
        Text {
            Layout.fillWidth: true
            text: "Lyrics"
            color: Appearance.palette.cream
            font.family: Appearance.ui.musicPlayer.bodyFont
            font.weight: Font.Medium
            font.pixelSize: Appearance.font.title
        }
        MusicButton {
            label: "Search"
            primary: root.tab === "search"
            accent: root.accent
            onClicked: root.tab = "search"
        }
        MusicButton {
            label: "Add my own"
            primary: root.manual
            accent: root.accent
            onClicked: root.tab = "manual"
        }
        MusicButton {
            label: "Timing"
            primary: root.tab === "timing"
            accent: root.accent
            onClicked: root.tab = "timing"
        }
    }

    RowLayout {
        visible: root.tab === "search"
        spacing: Appearance.space.compact
        MusicField {
            id: query
            Layout.fillWidth: true
            accent: root.accent
            placeholderText: "Artist and title"
            onAccepted: root.searchOnline()
        }
        MusicButton {
            label: "Find"
            primary: true
            accent: root.accent
            onClicked: root.searchOnline()
        }
    }
    Item {
        visible: root.tab === "search"
        Layout.fillWidth: true
        Layout.fillHeight: true

        // Fills the space whenever there is no list to show.
        Column {
            anchors.centerIn: parent
            width: Math.min(parent.width, 420)
            spacing: Appearance.space.cozy
            visible: root.phase !== "done"
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 76
                height: 76
                radius: 38
                color: Qt.rgba(root.accent.r, root.accent.g, root.accent.b, Appearance.stateOpacity.hoverStrong)
                Text {
                    id: hintIcon
                    anchors.centerIn: parent
                    text: root.hints[root.phase]?.[0] ?? ""
                    color: Qt.lighter(root.accent, Appearance.ui.musicPlayer.accentLightenStrong)
                    font.family: Appearance.materialIconFont
                    font.pixelSize: 32
                    RotationAnimation on rotation {
                        running: ComponentMaterial3Anim.enabled && root.phase === "searching"
                        loops: Animation.Infinite
                        from: 0
                        to: 360
                        duration: ComponentMaterial3Anim.presets.continuous.duration
                        easing.type: ComponentMaterial3Anim.presets.continuous.easing
                        onRunningChanged: if (!running)
                            hintIcon.rotation = 0
                    }
                }
            }
            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: root.hints[root.phase]?.[1] ?? ""
                color: Appearance.palette.cream
                font.family: Appearance.ui.musicPlayer.bodyFont
                font.pixelSize: Appearance.typography.heading.size
                font.weight: Font.Medium
            }
            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                text: root.hints[root.phase]?.[2] ?? ""
                color: Appearance.palette.cream
                opacity: Appearance.stateOpacity.muted
                font.family: Appearance.ui.musicPlayer.bodyFont
                font.pixelSize: Appearance.typography.meta.size
            }
        }

        ListView {
            id: results
            anchors.fill: parent
            visible: root.phase === "done"
            clip: true
            spacing: Appearance.space.compact
            boundsBehavior: Flickable.StopAtBounds
            model: root.found
            delegate: Rectangle {
                id: hit
                required property var modelData
                readonly property bool fits: root.duration > 0 && Math.abs(modelData.duration - root.duration) <= 3
                width: results.width
                height: 64
                radius: Appearance.ui.musicPlayer.listRowRadius
                color: area.containsMouse ? Qt.rgba(root.accent.r, root.accent.g, root.accent.b, Appearance.stateOpacity.hoverStrong) : Qt.rgba(Appearance.palette.cream.r, Appearance.palette.cream.g, Appearance.palette.cream.b, Appearance.stateOpacity.indicator)
                border.width: Appearance.border.standard
                border.color: Qt.rgba(Appearance.palette.cream.r, Appearance.palette.cream.g, Appearance.palette.cream.b, Appearance.stateOpacity.focus)
                RowLayout {
                    anchors {
                        fill: parent
                        leftMargin: 16
                        rightMargin: 16
                    }
                    spacing: Appearance.space.normal
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: Appearance.space.micro
                        Text {
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                            text: hit.modelData.trackName
                            color: Appearance.palette.cream
                            font.family: Appearance.ui.musicPlayer.bodyFont
                            font.pixelSize: Appearance.typography.bodyLarge.size
                            font.weight: Font.Medium
                        }
                        Text {
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                            text: hit.modelData.artistName
                            color: Appearance.palette.cream
                            opacity: Appearance.stateOpacity.muted
                            font.family: Appearance.ui.musicPlayer.bodyFont
                            font.pixelSize: Appearance.typography.labelMedium.size
                        }
                    }
                    Text {
                        text: root.clock(hit.modelData.duration)
                        color: hit.fits ? Qt.lighter(root.accent, Appearance.ui.musicPlayer.accentLightenStrong) : Appearance.palette.cream
                        opacity: hit.fits ? 1 : Appearance.stateOpacity.muted
                        font.family: Appearance.ui.musicPlayer.bodyFont
                        font.pixelSize: Appearance.typography.meta.size
                    }
                    Rectangle {
                        Layout.preferredWidth: 84
                        Layout.preferredHeight: 26
                        radius: 13
                        color: hit.modelData.syncedLyrics ? Qt.rgba(root.accent.r, root.accent.g, root.accent.b, Appearance.stateOpacity.focusRing) : "transparent"
                        border.width: hit.modelData.syncedLyrics ? 0 : 1
                        border.color: Qt.rgba(Appearance.palette.cream.r, Appearance.palette.cream.g, Appearance.palette.cream.b, Appearance.stateOpacity.focus)
                        Text {
                            anchors.centerIn: parent
                            text: hit.modelData.syncedLyrics ? "Synced" : "Text only"
                            color: Appearance.palette.cream
                            font.family: Appearance.ui.musicPlayer.bodyFont
                            font.pixelSize: Appearance.typography.labelMedium.size
                        }
                    }
                }
                MouseArea {
                    id: area
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.use(hit.modelData)
                }
            }
        }
    }

    Rectangle {
        visible: root.manual
        Layout.fillWidth: true
        Layout.fillHeight: true
        radius: Appearance.ui.musicPlayer.listRowRadius
        color: Qt.rgba(Appearance.palette.cream.r, Appearance.palette.cream.g, Appearance.palette.cream.b, Appearance.stateOpacity.indicator)
        border.width: Appearance.border.standard
        border.color: paste.activeFocus ? Qt.rgba(root.accent.r, root.accent.g, root.accent.b, Appearance.stateOpacity.focusRing) : Qt.rgba(Appearance.palette.cream.r, Appearance.palette.cream.g, Appearance.palette.cream.b, Appearance.stateOpacity.focus)

        Column {
            anchors.centerIn: parent
            width: parent.width - 48
            spacing: Appearance.space.cozy
            visible: paste.text === ""
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 76
                height: 76
                radius: 38
                color: Qt.rgba(root.accent.r, root.accent.g, root.accent.b, Appearance.stateOpacity.hoverStrong)
                Text {
                    anchors.centerIn: parent
                    text: "\uDB80\uDD92"
                    color: Qt.lighter(root.accent, Appearance.ui.musicPlayer.accentLightenStrong)
                    font.family: Appearance.materialIconFont
                    font.pixelSize: 32
                }
            }
            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: "Paste lyrics here"
                color: Appearance.palette.cream
                font.family: Appearance.ui.musicPlayer.bodyFont
                font.pixelSize: Appearance.typography.heading.size
                font.weight: Font.Medium
            }
            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                text: "Plain text, or with [mm:ss.xx] timestamps to stay in time."
                color: Appearance.palette.cream
                opacity: Appearance.stateOpacity.muted
                font.family: Appearance.ui.musicPlayer.bodyFont
                font.pixelSize: Appearance.typography.meta.size
            }
        }

        Flickable {
            id: scroller
            anchors {
                fill: parent
                margins: 16
            }
            clip: true
            contentHeight: paste.height
            boundsBehavior: Flickable.StopAtBounds
            TextEdit {
                id: paste
                width: scroller.width
                height: Math.max(scroller.height, contentHeight)
                color: Appearance.palette.cream
                selectionColor: root.accent
                selectByMouse: true
                wrapMode: TextEdit.Wrap
                font.family: Appearance.ui.musicPlayer.bodyFont
                font.pixelSize: Appearance.typography.bodyLarge.size
                onCursorRectangleChanged: {
                    const r = cursorRectangle;
                    if (r.y < scroller.contentY)
                        scroller.contentY = r.y;
                    else if (r.y + r.height > scroller.contentY + scroller.height)
                        scroller.contentY = r.y + r.height - scroller.height;
                }
            }
        }
    }
    RowLayout {
        visible: root.manual
        spacing: Appearance.space.compact
        MusicField {
            id: file
            Layout.fillWidth: true
            accent: root.accent
            placeholderText: "Or load a file: ~/Downloads/song.lrc"
            onAccepted: root.run(["lyrics-import", root.path, text])
        }
        MusicButton {
            label: "Load file"
            onClicked: root.run(["lyrics-import", root.path, file.text])
        }
    }

    Item {
        visible: root.tab === "timing"
        Layout.fillWidth: true
        Layout.fillHeight: true

        Column {
            anchors.centerIn: parent
            width: Math.min(parent.width, 460)
            spacing: Appearance.space.section
            Column {
                width: parent.width
                spacing: Appearance.space.micro
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: (root.offset > 0 ? "+" : "") + Number(root.offset.toFixed(3)) + " s"
                    color: root.offset === 0 ? Appearance.palette.cream : Qt.lighter(root.accent, Appearance.ui.musicPlayer.accentLightenStrong)
                    font.family: Appearance.ui.musicPlayer.bodyFont
                    font.pixelSize: 56
                    font.weight: Font.Light
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: root.offset === 0 ? "Original timing" : "Lyrics show " + (root.offset > 0 ? "later" : "earlier")
                    color: Appearance.palette.cream
                    opacity: Appearance.stateOpacity.muted
                    font.family: Appearance.ui.musicPlayer.bodyFont
                    font.pixelSize: Appearance.typography.meta.size
                }
            }

            // The panel covers the player, so show the live line here while syncing.
            Rectangle {
                width: parent.width
                height: 84
                radius: Appearance.ui.musicPlayer.listRowRadius
                visible: root.path === ServiceLyrics.localPath && ServiceLyrics.lines.length > 0
                color: Qt.rgba(root.accent.r, root.accent.g, root.accent.b, Appearance.stateOpacity.hoverStrong)
                Column {
                    anchors.centerIn: parent
                    width: parent.width - 32
                    spacing: Appearance.space.compact
                    Repeater {
                        model: 2
                        Text {
                            required property int index
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            elide: Text.ElideRight
                            text: ServiceLyrics.lines[ServiceLyrics.lineIndex + index]?.text || "♪"
                            color: Appearance.palette.cream
                            opacity: index === 0 ? 1 : 0.45
                            font.family: Appearance.ui.musicPlayer.bodyFont
                            font.pixelSize: index === 0 ? Appearance.typography.bodyLarge.size : Appearance.typography.meta.size
                        }
                    }
                }
            }

            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: Appearance.space.normal
                MusicButton {
                    anchors.verticalCenter: parent.verticalCenter
                    label: "− Earlier"
                    onClicked: root.shift(-1)
                }
                MusicField {
                    id: amount
                    width: 96
                    accent: root.accent
                    text: "0.5"
                    horizontalAlignment: TextInput.AlignHCenter
                }
                MusicButton {
                    anchors.verticalCenter: parent.verticalCenter
                    label: "+ Later"
                    onClicked: root.shift(1)
                }
            }

            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: Appearance.space.tight
                Repeater {
                    model: ["s", "ms"]
                    MusicButton {
                        required property string modelData
                        label: modelData === "s" ? "Seconds" : "Milliseconds"
                        primary: root.unit === modelData
                        accent: root.accent
                        onClicked: root.setUnit(modelData)
                    }
                }
            }

            MusicButton {
                anchors.horizontalCenter: parent.horizontalCenter
                visible: root.offset !== 0
                label: "Reset to original"
                onClicked: root.run(["offset", root.path, "0"])
            }
        }
    }

    RowLayout {
        Text {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: root.status
            color: Appearance.palette.cream
            font.family: Appearance.ui.musicPlayer.bodyFont
        }
        MusicButton {
            readonly property bool hidden: ServiceLyrics.hidden[root.path] === true
            label: root.saved ? "Remove saved lyrics" : hidden ? "Allow auto lyrics" : "Remove auto lyrics"
            onClicked: {
                if (root.saved) {
                    root.run(["lyrics-rm", root.path]);
                    return;
                }
                ServiceLyrics.setHidden(root.path, !hidden);
                root.done();
            }
        }
        MusicButton {
            label: "Back"
            onClicked: root.done()
        }
        MusicButton {
            visible: root.manual
            label: "Save lyrics"
            primary: true
            accent: root.accent
            onClicked: root.run(["lyrics-set", root.path, paste.text])
        }
    }
}
