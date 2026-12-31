pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell.Widgets
import "../.."

Item {
    id: stage

    property var colors: ServiceColors
    readonly property var cfg: Config

    property var backend
    property bool active: false
    signal closeRequested

    // True while the pointer is anywhere over this player surface. The window
    // uses it to take keyboard focus only when the user is actually on this
    // monitor, and hand it back as soon as the pointer leaves.
    readonly property bool pointerInside: hover.hovered

    property bool idle: false
    property var shown: null
    property real infoOpacity: 1
    property bool bgOn: false
    property bool listOpen: false
    property string page: "list"
    property string editPath: ""
    property var menuTrack: null
    property real menuY: 0
    property int dragFrom: -1
    property int dragTo: -1
    property real dragY: 0
    property real scrubPosition: -1
    readonly property real shownPosition: scrubPosition >= 0 ? scrubPosition : (backend ? backend.position : 0)

    // Search state and the filtered index belong to the music service. The
    // worker keeps them ready from shell startup, so opening the list is free.
    readonly property string query: backend && backend.canList ? ServiceMusic.query : ""
    readonly property int selected: backend && backend.canList ? ServiceMusic.selected : 0
    readonly property var results: backend && backend.canList ? ServiceMusic.searchResults : []
    property color accent: backend ? backend.accent : (cfg.colors.primary ?? cfg.palette.accent)
    readonly property color bone: cfg.palette.cream
    readonly property string trackKey: backend ? backend.title + "|" + backend.cover : ""

    focus: true
    Behavior on accent {
        ColorAnimation {
            duration: ComponentMaterial3Anim.presets.ambient.duration
            easing.type: ComponentMaterial3Anim.presets.ambient.easing
        }
    }

    readonly property real lyricsRow: height * 0.2 / 3

    onActiveChanged: {
        if (active) {
            ServiceCava.acquire();
            forceActiveFocus();
            Qt.callLater(() => {
                if (active)
                    forceActiveFocus();
                snapLyrics();
            });
        } else {
            ServiceCava.release();
            listOpen = false;
            page = "list";
            menuTrack = null;
            scrubPosition = -1;
        }
    }
    onTrackKeyChanged: swap.restart()
    Component.onCompleted: {
        shown = snapshot();
        bgOn = true;
    }

    function snapshot() {
        return {
            title: backend.title,
            artist: backend.artist,
            cover: backend.cover
        };
    }
    function fmt(ms) {
        const s = Math.max(0, Math.floor(ms / 1000));
        return Math.floor(s / 60) + ":" + ("0" + (s % 60)).slice(-2);
    }
    function wake() {
        idle = false;
        idleTimer.restart();
    }
    function setScrubFromX(x, width) {
        const duration = backend ? backend.duration : 0;
        if (duration <= 0 || width <= 0)
            return;
        const ratio = Math.max(0, Math.min(1, x / width));
        scrubPosition = ratio * duration;
    }

    function openList() {
        ServiceMusic.openList();
        search.clear();
        page = "list";
        menuTrack = null;
        listOpen = true;
        Qt.callLater(() => {
            search.focusInput();
            const k = ServiceMusic.indexOfTrackIndex(backend.currentIndex);
            ServiceMusic.setSelected(k >= 0 ? k : 0);
            if (k >= 0)
                songList.positionViewAtIndex(k, ListView.Center);
        });
    }
    function moveSelection(d) {
        if (results.length === 0)
            return;
        ServiceMusic.moveSelection(d);
        songList.positionViewAtIndex(ServiceMusic.selected, ListView.Contain);
    }
    function closeList() {
        listOpen = false;
        page = "list";
        menuTrack = null;
        dragFrom = -1;
        forceActiveFocus();
    }
    function showPage(name) {
        editPath = menuTrack.path;
        menuTrack = null;
        forceActiveFocus();
        page = name;
    }
    function backToList() {
        page = "list";
        Qt.callLater(() => search.focusInput());
    }
    function openMenu(track, item) {
        menuY = item.mapToItem(panel, 0, item.height).y;
        menuTrack = track;
    }
    // y is in list viewport coordinates; the target is the row slot under the pointer.
    function dragMove(y) {
        dragY = y;
        const slot = cfg.musicPlayer.listRowHeight + cfg.musicPlayer.listSpacing;
        dragTo = Math.max(0, Math.min(results.length - 1, Math.floor((y + songList.contentY - songList.originY) / slot)));
    }
    function drop() {
        const from = dragFrom;
        const to = dragTo;
        const y = songList.contentY;
        dragFrom = -1;
        if (from < 0)
            return;
        ServiceMusic.moveTrack(from, to);
        songList.forceLayout();
        songList.contentY = y;
    }
    function pickTrack(i) {
        backend.playTrack(i);
        closeList();
    }
    function snapLyrics() {
        lyricsView.positionViewAtIndex(Math.max(0, ServiceLyrics.lineIndex), ListView.Center);
    }

    Keys.onPressed: event => {
        if (!backend)
            return;
        wake();
        if (event.key === Qt.Key_Tab && !(listOpen && page !== "list")) {
            if (backend.canList && !listOpen)
                openList();
            event.accepted = true;
            return;
        }
        if (listOpen) {
            if (event.key === Qt.Key_Escape) {
                if (menuTrack)
                    menuTrack = null;
                else if (page !== "list")
                    backToList();
                else
                    closeList();
            }
            return;
        }
        if (event.key === Qt.Key_Shift) {
            backend.toggleShuffle();
            event.accepted = true;
            return;
        }
        if (event.key === Qt.Key_0) {
            backend.seek(0);
            event.accepted = true;
            return;
        }
        switch (event.key) {
        case Qt.Key_Space:
            backend.togglePlayback();
            break;
        case Qt.Key_Right:
            backend.seek(backend.position + cfg.musicPlayer.seekStepMs);
            break;
        case Qt.Key_Left:
            backend.seek(backend.position - cfg.musicPlayer.seekStepMs);
            break;
        case Qt.Key_Up:
            backend.nudgeVolume(cfg.musicPlayer.volumeStep);
            event.accepted = true;
            break;
        case Qt.Key_Down:
            backend.nudgeVolume(-cfg.musicPlayer.volumeStep);
            event.accepted = true;
            break;
        case Qt.Key_N:
            backend.next();
            break;
        case Qt.Key_P:
            backend.prev();
            break;
        case Qt.Key_S:
            backend.toggleShuffle();
            break;
        case Qt.Key_R:
            if (backend.canRepeat)
                backend.toggleRepeat();
            break;
        case Qt.Key_Escape:
        case Qt.Key_Q:
            closeRequested();
            break;
        }
    }

    HoverHandler {
        id: hover
        cursorShape: stage.idle ? Qt.BlankCursor : Qt.ArrowCursor
        onPointChanged: stage.wake()
    }
    TapHandler {
        onTapped: if (!stage.listOpen)
            stage.forceActiveFocus()
    }
    Timer {
        id: idleTimer
        interval: cfg.musicPlayer.idleTimeoutMs
        running: stage.active && stage.backend.playing
        onTriggered: if (stage.backend.playing)
            stage.idle = true
    }
    Connections {
        target: stage.backend
        function onPlayingChanged() {
            stage.wake();
        }
    }
    Connections {
        target: ServiceLyrics
        function onChecked() {
            stage.snapLyrics();
        }
    }

    SequentialAnimation {
        id: swap
        ScriptAction {
            script: stage.bgOn = false
        }
        NumberAnimation {
            target: stage
            property: "infoOpacity"
            to: 0
            duration: ComponentMaterial3Anim.presets.emphasized.duration
            easing.type: ComponentMaterial3Anim.presets.emphasized.easing
        }
        ScriptAction {
            script: stage.shown = stage.snapshot()
        }
        NumberAnimation {
            target: stage
            property: "infoOpacity"
            to: 1
            duration: ComponentMaterial3Anim.presets.spatial.duration
            easing.type: ComponentMaterial3Anim.presets.spatial.easing
        }
        ScriptAction {
            script: stage.bgOn = true
        }
    }

    component IconButton: Item {
        id: btn
        property string path
        property bool active: false
        property color activeColor: cfg.palette.cream
        // Passive buttons only draw; the parent owns the input and reports hover.
        property bool passive: false
        property bool hovering: false
        readonly property bool lit: passive ? hovering : ma.containsMouse
        signal clicked
        width: cfg.musicPlayer.controlSize + 12
        height: width
        Rectangle {
            anchors.fill: parent
            radius: cfg.musicPlayer.topRadius
            color: stage.bone
            opacity: btn.lit ? 0.1 : 0
        }
        Shape {
            anchors.centerIn: parent
            width: cfg.musicPlayer.iconBoxSize
            height: cfg.musicPlayer.iconBoxSize
            layer.enabled: true
            layer.samples: 4
            ShapePath {
                fillColor: btn.active ? btn.activeColor : cfg.palette.cream
                strokeWidth: -1
                PathSvg {
                    path: btn.path
                }
            }
        }
        MouseArea {
            id: ma
            anchors.fill: parent
            enabled: !btn.passive
            hoverEnabled: true
            onClicked: btn.clicked()
        }
    }

    component SongSearch: Item {
        id: bar
        property color accent: stage.accent
        property alias text: input.text
        property string icon: ""
        property string placeholder: "Search..."
        signal accepted
        signal escapePressed
        signal up
        signal down
        signal textEdited(string text)
        property string actionIcon: ""
        property bool busy: false
        signal action

        implicitHeight: cfg.musicPlayer.searchHeight
        function focusInput() {
            input.forceActiveFocus();
        }
        function clear() {
            input.clear();
        }

        Rectangle {
            anchors.fill: parent
            radius: cfg.musicPlayer.searchRadius
            color: Qt.rgba(stage.bone.r, stage.bone.g, stage.bone.b, Appearance.stateOpacity.indicator)
            border.width: Appearance.border.standard
            border.color: input.activeFocus ? Qt.rgba(bar.accent.r, bar.accent.g, bar.accent.b, Appearance.stateOpacity.focusRing) : Qt.rgba(stage.bone.r, stage.bone.g, stage.bone.b, Appearance.stateOpacity.focus)
            Behavior on border.color {
                ColorAnimation {
                    duration: ComponentMaterial3Anim.presets.standard.duration
                    easing.type: ComponentMaterial3Anim.presets.standard.easing
                }
            }

            RowLayout {
                anchors {
                    fill: parent
                    margins: cfg.musicPlayer.searchMargin
                }
                spacing: Appearance.space.normal

                Rectangle {
                    Layout.preferredWidth: cfg.musicPlayer.searchIconBox
                    Layout.preferredHeight: cfg.musicPlayer.searchIconBox
                    radius: cfg.musicPlayer.searchIconRadius
                    color: Qt.rgba(bar.accent.r, bar.accent.g, bar.accent.b, Appearance.stateOpacity.hoverStrong)
                    Text {
                        anchors.centerIn: parent
                        text: bar.icon
                        font.family: Appearance.materialIconFont
                        font.pixelSize: Appearance.typography.mediumTitle.size
                        color: Qt.lighter(bar.accent, cfg.musicPlayer.accentLightenStrong)
                    }
                }

                TextField {
                    id: input
                    Layout.fillWidth: true
                    focus: true
                    color: stage.bone
                    font.family: cfg.musicPlayer.bodyFont
                    font.pixelSize: Appearance.typography.meta.size
                    placeholderText: bar.placeholder
                    placeholderTextColor: Qt.rgba(stage.bone.r, stage.bone.g, stage.bone.b, Appearance.stateOpacity.medium)
                    selectionColor: bar.accent
                    selectedTextColor: stage.bone
                    selectByMouse: true
                    background: Item {}
                    onTextChanged: bar.textEdited(text)
                    Keys.onReturnPressed: event => {
                        bar.accepted();
                        event.accepted = true;
                    }
                    Keys.onEnterPressed: event => {
                        bar.accepted();
                        event.accepted = true;
                    }
                    Keys.onUpPressed: event => {
                        bar.up();
                        event.accepted = true;
                    }
                    Keys.onDownPressed: event => {
                        bar.down();
                        event.accepted = true;
                    }
                    Keys.onEscapePressed: bar.escapePressed()
                }

                Rectangle {
                    visible: bar.actionIcon !== ""
                    Layout.preferredWidth: cfg.musicPlayer.searchIconBox
                    Layout.preferredHeight: cfg.musicPlayer.searchIconBox
                    radius: cfg.musicPlayer.searchIconRadius
                    color: Qt.rgba(bar.accent.r, bar.accent.g, bar.accent.b, actionArea.containsMouse ? Appearance.stateOpacity.focusRing : Appearance.stateOpacity.hoverStrong)
                    Text {
                        id: actionGlyph
                        anchors.centerIn: parent
                        text: bar.actionIcon
                        font.family: Appearance.materialIconFont
                        font.pixelSize: Appearance.typography.mediumTitle.size
                        color: Qt.lighter(bar.accent, cfg.musicPlayer.accentLightenStrong)
                        RotationAnimation on rotation {
                            running: ComponentMaterial3Anim.enabled && bar.busy
                            loops: Animation.Infinite
                            from: 0
                            to: 360
                            duration: ComponentMaterial3Anim.presets.continuous.duration
                            easing.type: ComponentMaterial3Anim.presets.continuous.easing
                            onRunningChanged: if (!running)
                                actionGlyph.rotation = 0
                        }
                    }
                    MouseArea {
                        id: actionArea
                        anchors.fill: parent
                        hoverEnabled: true
                        enabled: !bar.busy
                        cursorShape: Qt.PointingHandCursor
                        onClicked: bar.action()
                    }
                }
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        color: stage.accent
        opacity: stage.bgOn ? cfg.musicPlayer.ambientGlowOpacity : 0
        Behavior on opacity {
            NumberAnimation {
                duration: ComponentMaterial3Anim.presets.ambient.duration
                easing.type: ComponentMaterial3Anim.presets.ambient.easing
            }
        }
    }
    Image {
        id: bgSrc
        anchors.fill: parent
        visible: false
        source: stage.shown ? stage.shown.cover : ""
        sourceSize: Qt.size(256, 256)
        asynchronous: true
        cache: true
        fillMode: Image.PreserveAspectCrop
    }
    MultiEffect {
        anchors.fill: parent
        anchors.margins: -stage.width * 0.1
        source: bgSrc
        blurEnabled: true
        blur: 1.0
        blurMax: 64
        saturation: 0.35
        opacity: stage.bgOn && stage.shown && stage.shown.cover ? 0.55 : 0
        Behavior on opacity {
            NumberAnimation {
                duration: ComponentMaterial3Anim.presets.ambient.duration
                easing.type: ComponentMaterial3Anim.presets.ambient.easing
            }
        }
    }
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop {
                position: 0
                color: Qt.rgba(colors.surface.r, colors.surface.g, colors.surface.b, Appearance.stateOpacity.scrim)
            }
            GradientStop {
                position: 1
                color: Qt.rgba(colors.surface.r, colors.surface.g, colors.surface.b, Appearance.stateOpacity.onSurfaceStrong)
            }
        }
    }

    Row {
        anchors {
            left: parent.left
            right: parent.right
            bottom: parent.bottom
        }
        height: stage.height * 0.34
        Repeater {
            model: 96
            Item {
                required property int index
                width: stage.width / 96
                height: parent.height
                Rectangle {
                    anchors {
                        horizontalCenter: parent.horizontalCenter
                        bottom: parent.bottom
                    }
                    width: parent.width * 0.5
                    height: Math.max(2, (ServiceCava.bars[parent.index] || 0) / 100 * parent.height * 0.95)
                    color: stage.accent
                    opacity: Appearance.stateOpacity.muted
                    Behavior on height {
                        NumberAnimation {
                            duration: ComponentMaterial3Anim.presets.micro.duration
                            easing.type: ComponentMaterial3Anim.presets.micro.easing
                        }
                    }
                }
            }
        }
    }

    Item {
        id: content
        anchors {
            fill: parent
            leftMargin: stage.width * 0.08
            rightMargin: stage.width * 0.08
            bottomMargin: stage.height * 0.08
        }
        visible: stage.backend.hasTrack
        opacity: stage.infoOpacity
        readonly property real coverSize: Math.min(stage.height * 0.62, stage.width * 0.38)

        ClippingRectangle {
            id: cover
            width: content.coverSize
            height: content.coverSize
            radius: cfg.musicPlayer.artRadius + 2
            anchors.verticalCenter: parent.verticalCenter
            color: Qt.darker(stage.bone, cfg.musicPlayer.shadowDarken)
            visible: false
            Rectangle {
                anchors.fill: parent
                visible: !(stage.shown && stage.shown.cover)
                gradient: Gradient {
                    GradientStop {
                        position: 0
                        color: stage.accent
                    }
                    GradientStop {
                        position: 1
                        color: Qt.darker(stage.accent, cfg.musicPlayer.accentDarken)
                    }
                }
            }
            Image {
                anchors.fill: parent
                source: stage.shown ? stage.shown.cover : ""
                // The scan cache already holds the cover on disk; decode only
                // as many pixels as the card can show (2x for hidpi).
                sourceSize: Qt.size(cover.width * 2, cover.height * 2)
                asynchronous: true
                cache: true
                fillMode: Image.PreserveAspectCrop
            }
        }
        // A soft, cover-colored halo behind the artwork. The full-window wash
        // above sets the mood; this keeps the glow visually anchored to the song.
        Rectangle {
            id: glowSource
            width: content.coverSize * 1.05
            height: content.coverSize * 1.05
            anchors.centerIn: cover
            radius: width / 2
            color: stage.accent
            visible: false
        }
        MultiEffect {
            anchors.centerIn: cover
            width: glowSource.width * 1.9
            height: glowSource.height * 1.9
            source: glowSource
            blurEnabled: true
            blur: 1.0
            blurMax: 64
            opacity: stage.backend.hasTrack ? cfg.musicPlayer.ambientGlowOpacity : 0

            Behavior on opacity {
                NumberAnimation {
                    duration: ComponentMaterial3Anim.presets.ambient.duration
                    easing.type: ComponentMaterial3Anim.presets.ambient.easing
                }
            }
        }
        MultiEffect {
            anchors.fill: cover
            source: cover
            shadowEnabled: true
            shadowColor: stage.accent
            shadowOpacity: 0.7
            shadowBlur: 1.0
            shadowVerticalOffset: 30
            scale: stage.backend.playing ? 1 : 0.94
            Behavior on scale {
                NumberAnimation {
                    duration: ComponentMaterial3Anim.presets.ambient.duration
                    easing.type: ComponentMaterial3Anim.presets.quick.easing
                }
            }
        }

        Column {
            anchors {
                left: cover.right
                leftMargin: stage.width * 0.07
                right: parent.right
                verticalCenter: parent.verticalCenter
            }
            spacing: stage.height * 0.024
            Text {
                width: parent.width
                height: stage.height * 0.34
                text: stage.shown ? stage.shown.title : ""
                color: stage.bone
                font.family: cfg.musicPlayer.titleFont
                font.pixelSize: Math.min(stage.width * cfg.musicPlayer.titleScale, cfg.musicPlayer.titleMax)
                font.letterSpacing: -2
                fontSizeMode: Text.Fit
                minimumPixelSize: 44
                wrapMode: Text.WordWrap
                verticalAlignment: Text.AlignBottom
                lineHeight: 0.95
                lineHeightMode: Text.ProportionalHeight
            }
            Text {
                width: parent.width
                elide: Text.ElideRight
                text: stage.shown ? stage.shown.artist : ""
                color: stage.bone
                opacity: Appearance.stateOpacity.soft
                font.family: cfg.musicPlayer.bodyFont
                font.weight: Font.Light
                font.pixelSize: Math.max(16, stage.width * 0.017)
            }

            Item {
                width: parent.width
                height: ServiceLyrics.hasLyrics ? stage.height * 0.2 : 0
                clip: true
                opacity: ServiceLyrics.hasLyrics ? 1 : 0
                Behavior on height {
                    NumberAnimation {
                        duration: ComponentMaterial3Anim.presets.emphasized.duration
                        easing.type: ComponentMaterial3Anim.presets.quick.easing
                    }
                }
                Behavior on opacity {
                    NumberAnimation {
                        duration: ComponentMaterial3Anim.presets.emphasized.duration
                        easing.type: ComponentMaterial3Anim.presets.emphasized.easing
                    }
                }

                ListView {
                    id: lyricsView
                    anchors {
                        left: parent.left
                        right: parent.right
                        top: parent.top
                    }
                    height: stage.height * 0.2
                    model: ServiceLyrics.lines
                    interactive: false
                    currentIndex: Math.max(0, ServiceLyrics.lineIndex)
                    highlightRangeMode: ListView.StrictlyEnforceRange
                    preferredHighlightBegin: stage.lyricsRow
                    preferredHighlightEnd: stage.lyricsRow * 2
                    highlightMoveDuration: 350

                    delegate: Text {
                        required property var modelData
                        required property int index
                        readonly property bool current: index === ServiceLyrics.lineIndex
                        width: lyricsView.width
                        height: stage.lyricsRow
                        text: modelData.text || "♪"
                        verticalAlignment: Text.AlignVCenter
                        elide: Text.ElideRight
                        color: current ? Qt.lighter(stage.accent, cfg.musicPlayer.accentLightenStrong) : stage.bone
                        opacity: current ? 1 : 0.4
                        font.family: cfg.musicPlayer.bodyFont
                        font.weight: current ? Font.Medium : Font.Light
                        font.pixelSize: Math.max(16, stage.width * (current ? 0.0165 : 0.0135))
                        Behavior on opacity {
                            NumberAnimation {
                                duration: ComponentMaterial3Anim.presets.emphasized.duration
                                easing.type: ComponentMaterial3Anim.presets.emphasized.easing
                            }
                        }
                        Behavior on color {
                            ColorAnimation {
                                duration: ComponentMaterial3Anim.presets.emphasized.duration
                                easing.type: ComponentMaterial3Anim.presets.emphasized.easing
                            }
                        }
                    }
                }
            }
            Text {
                topPadding: stage.height * 0.04
                width: parent.width
                elide: Text.ElideRight
                text: stage.backend.nextTitle ? "Next: " + stage.backend.nextTitle : ""
                color: stage.bone
                opacity: Appearance.stateOpacity.selectedBorder
                font.family: cfg.musicPlayer.bodyFont
                font.weight: Font.Light
                font.pixelSize: Math.max(13, stage.width * 0.01)
            }
        }
    }

    Text {
        anchors.centerIn: parent
        visible: !stage.backend.hasTrack
        text: stage.backend.emptyText
        color: stage.bone
        opacity: Appearance.stateOpacity.subtle
        font.family: cfg.musicPlayer.titleFont
        font.pixelSize: Math.max(32, stage.width * 0.03)
    }

    Item {
        id: bar
        anchors {
            left: parent.left
            right: parent.right
            bottom: parent.bottom
            leftMargin: stage.width * 0.08
            rightMargin: stage.width * 0.08
            bottomMargin: stage.height * 0.05
        }
        height: cfg.musicPlayer.rowHeight
        opacity: stage.idle ? 0 : 1
        Behavior on opacity {
            NumberAnimation {
                duration: ComponentMaterial3Anim.presets.micro.duration
                easing.type: ComponentMaterial3Anim.presets.micro.easing
            }
        }

        Text {
            id: curT
            anchors {
                left: parent.left
                verticalCenter: parent.verticalCenter
            }
            width: cfg.musicPlayer.controlButtonWidth
            text: stage.fmt(stage.shownPosition)
            color: stage.bone
            opacity: Appearance.stateOpacity.soft
            font.family: cfg.musicPlayer.bodyFont
            font.pixelSize: Appearance.typography.meta.size
        }
        Row {
            id: btns
            anchors {
                left: curT.right
                leftMargin: cfg.musicPlayer.controlsLeftMargin
                verticalCenter: parent.verticalCenter
            }
            spacing: cfg.musicPlayer.controlSpacing
            IconButton {
                path: "M6 6h2v12H6zM9.5 12 18 6v12z"
                onClicked: stage.backend.prev()
            }
            IconButton {
                path: stage.backend.playing ? "M6 5h4v14H6zm8 0h4v14h-4z" : "M8 5v14l11-7z"
                onClicked: stage.backend.togglePlayback()
            }
            IconButton {
                path: "M16 6h2v12h-2zM6 18V6l8.5 6z"
                onClicked: stage.backend.next()
            }
        }
        Item {
            id: volCtl

            readonly property int iconW: cfg.musicPlayer.controlSize + 12
            readonly property int sliderW: 96
            readonly property real knob: cfg.musicPlayer.progressDotSize
            readonly property bool usable: !!stage.backend && stage.backend.hasVolume !== false
            readonly property real level: {
                if (!stage.backend)
                    return 0;
                if (stage.backend.volumeLevel !== undefined && stage.backend.volumeLevel >= 0)
                    return stage.backend.volumeLevel;
                if (stage.backend.volume !== undefined)
                    return Math.round(Number(stage.backend.volume) * 100);
                return 0;
            }

            // While dragging (and briefly after) show the level being set, not the
            // one the audio server last reported, which lags behind the cursor.
            property real dragLevel: 0
            property real mutedFrom: 50
            readonly property bool engaged: volArea.dragging || settle.running
            readonly property real shownLevel: Math.max(0, Math.min(100, engaged ? dragLevel : level))
            readonly property bool lit: usable && (volArea.containsMouse || volArea.dragging)
            readonly property bool revealed: lit || hold.running
            onLitChanged: if (!lit)
                hold.restart()

            readonly property string pathOff: "M16.5 12c0-1.77-1.02-3.29-2.5-4.03v2.21l2.45 2.45c.03-.2.05-.41.05-.63zm2.5 0c0 .94-.2 1.82-.54 2.64l1.51 1.51C20.63 14.91 21 13.5 21 12c0-4.28-2.99-7.86-7-8.77v2.06c2.89.86 5 3.54 5 6.71zM4.27 3L3 4.27 7.73 9H3v6h4l5 5v-6.73l4.25 4.25c-.67.52-1.42.93-2.25 1.18v2.06c1.38-.31 2.63-.95 3.69-1.81L19.73 21 21 19.73l-9-9L4.27 3zM12 4L9.91 6.09 12 8.18V4z"
            readonly property string pathDown: "M18.5 12c0-1.77-1.02-3.29-2.5-4.03v8.05c1.48-.73 2.5-2.25 2.5-4.02zM5 9v6h4l5 5V4L9 9H5z"
            readonly property string pathUp: "M3 9v6h4l5 5V4L7 9H3zm13.5 3c0-1.77-1.02-3.29-2.5-4.03v8.05c1.48-.73 2.5-2.25 2.5-4.02zM14 3.23v2.06c2.89.86 5 3.54 5 6.71s-2.11 5.85-5 6.71v2.06c4.01-.91 7-4.49 7-8.77s-2.99-7.86-7-8.77z"

            function setLevel(pct, live) {
                if (!usable)
                    return;
                dragLevel = Math.max(0, Math.min(100, Math.round(pct)));
                stage.backend.setVolumeLevel(dragLevel, live);
            }
            function dragTo(x) {
                setLevel((x - iconW - knob / 2) / (sliderW - knob) * 100, true);
            }
            function finishDrag() {
                setLevel(dragLevel, false);
                settle.restart();
            }
            function toggleMute() {
                if (shownLevel > 0) {
                    mutedFrom = shownLevel;
                    setLevel(0, false);
                } else {
                    setLevel(mutedFrom > 0 ? mutedFrom : 50, false);
                }
                settle.restart();
            }
            function wheelStep(e) {
                const delta = e.angleDelta.y !== 0 ? e.angleDelta.y : e.angleDelta.x;
                if (!usable || delta === 0)
                    return;
                const step = Math.max(1, Math.round(Math.abs(Number(cfg.musicPlayer.volumeStep ?? 0.05)) * 100));
                setLevel(shownLevel + (delta > 0 ? step : -step), true);
                settle.restart();
                e.accepted = true;
            }

            anchors {
                left: btns.right
                leftMargin: cfg.musicPlayer.controlsLeftMargin
                verticalCenter: parent.verticalCenter
            }
            width: iconW + (revealed ? sliderW : 0)
            height: parent.height
            visible: !!stage.backend && stage.backend.hasTrack && (stage.backend.hasVolume === undefined || stage.backend.hasVolume || stage.backend.volume !== undefined)
            opacity: stage.backend && stage.backend.hasVolume === false ? Appearance.stateOpacity.disabled : 1

            Behavior on width {
                NumberAnimation {
                    duration: ComponentMaterial3Anim.presets.quick.duration
                    easing.type: ComponentMaterial3Anim.presets.quick.easing
                }
            }

            // Keeps the slider open for a moment after the cursor drifts off it.
            Timer {
                id: hold
                interval: 450
            }
            Timer {
                id: settle
                interval: 600
            }

            IconButton {
                passive: true
                hovering: volCtl.lit
                anchors.verticalCenter: parent.verticalCenter
                active: volCtl.lit
                activeColor: Qt.lighter(stage.accent, cfg.musicPlayer.accentLighten)
                path: volCtl.shownLevel <= 0 ? volCtl.pathOff : (volCtl.shownLevel < ServiceAudio.unityVolume / 2 ? volCtl.pathDown : volCtl.pathUp)
            }

            // Same line-and-dot look as the progress bar, opened inline next to the icon.
            Item {
                x: volCtl.iconW
                width: Math.max(0, volCtl.width - volCtl.iconW)
                height: parent.height
                clip: true
                visible: width > 0
                opacity: volCtl.revealed ? 1 : 0
                Behavior on opacity {
                    NumberAnimation {
                        duration: ComponentMaterial3Anim.presets.quick.duration
                        easing.type: ComponentMaterial3Anim.presets.quick.easing
                    }
                }

                Rectangle {
                    x: volCtl.knob / 2
                    width: volCtl.sliderW - volCtl.knob
                    height: cfg.musicPlayer.progressTrackHeight
                    anchors.verticalCenter: parent.verticalCenter
                    color: Qt.rgba(stage.bone.r, stage.bone.g, stage.bone.b, Appearance.stateOpacity.hover)

                    Rectangle {
                        height: parent.height
                        width: parent.width * volCtl.shownLevel / 100
                        color: stage.bone

                        Rectangle {
                            width: volCtl.knob
                            height: width
                            radius: width / 2
                            x: parent.width - width / 2
                            anchors.verticalCenter: parent.verticalCenter
                            color: stage.bone
                        }
                    }
                }
            }

            // One input area over icon and slider, so hover never drops in between.
            MouseArea {
                id: volArea
                anchors.fill: parent
                enabled: volCtl.usable
                hoverEnabled: true
                preventStealing: true
                cursorShape: Qt.PointingHandCursor
                property bool dragging: false
                property bool pressedOnIcon: true

                onPressed: mouse => {
                    pressedOnIcon = mouse.x < volCtl.iconW;
                    dragging = !pressedOnIcon;
                    if (dragging)
                        volCtl.dragTo(mouse.x);
                }
                onPositionChanged: mouse => {
                    if (dragging)
                        volCtl.dragTo(mouse.x);
                }
                onReleased: {
                    if (dragging)
                        volCtl.finishDrag();
                    dragging = false;
                }
                onCanceled: {
                    if (dragging)
                        volCtl.finishDrag();
                    dragging = false;
                }
                onClicked: mouse => {
                    if (pressedOnIcon && mouse.x < volCtl.iconW)
                        volCtl.toggleMute();
                }
                onWheel: wheel => volCtl.wheelStep(wheel)
            }
        }

        Item {
            id: track
            anchors {
                left: volCtl.right
                leftMargin: Appearance.space.normal
                right: listBtn.left
                rightMargin: cfg.musicPlayer.trackRightMargin
                verticalCenter: parent.verticalCenter
            }
            height: cfg.musicPlayer.progressHandleHeight
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width
                height: cfg.musicPlayer.progressTrackHeight
                color: Qt.rgba(stage.bone.r, stage.bone.g, stage.bone.b, Appearance.stateOpacity.hover)
                Rectangle {
                    height: parent.height
                    color: stage.bone
                    width: stage.backend.duration > 0 ? parent.width * Math.min(1, stage.shownPosition / stage.backend.duration) : 0
                    Rectangle {
                        width: cfg.musicPlayer.progressDotSize
                        height: cfg.musicPlayer.progressDotSize
                        radius: cfg.musicPlayer.progressDotRadius
                        x: parent.width - cfg.musicPlayer.progressDotOffsetX
                        y: cfg.musicPlayer.progressDotOffsetY
                        color: stage.bone
                    }
                }
            }
            MouseArea {
                anchors.fill: parent
                preventStealing: true
                cursorShape: Qt.PointingHandCursor

                onPressed: mouse => {
                    stage.setScrubFromX(mouse.x, width);
                    mouse.accepted = true;
                }
                onPositionChanged: mouse => {
                    if (stage.scrubPosition >= 0)
                        stage.setScrubFromX(mouse.x, width);
                }
                onReleased: mouse => {
                    if (stage.scrubPosition >= 0) {
                        stage.backend.seek(stage.scrubPosition);
                        stage.scrubPosition = -1;
                    }
                    mouse.accepted = true;
                }
                onCanceled: stage.scrubPosition = -1
            }
        }
        IconButton {
            id: repeatBtn
            anchors {
                right: shuf.left
                rightMargin: cfg.musicPlayer.controlRightMargin
                verticalCenter: parent.verticalCenter
            }
            visible: stage.backend.canRepeat === true
            width: visible ? cfg.musicPlayer.controlSize + 12 : 0
            active: stage.backend.repeat === true
            activeColor: Qt.lighter(stage.accent, cfg.musicPlayer.accentLighten)
            path: "M7 7h10v3l4-4-4-4v3H5v6h2V7zm10 10H7v-3l-4 4 4 4v-3h12v-6h-2v4zm-4-2V9h-1l-2 1v1h1.5v4H13z"
            onClicked: stage.backend.toggleRepeat()
        }
        IconButton {
            id: listBtn
            anchors {
                right: repeatBtn.left
                rightMargin: cfg.musicPlayer.controlRightMargin
                verticalCenter: parent.verticalCenter
            }
            visible: stage.backend.canList === true
            width: visible ? cfg.musicPlayer.controlSize + 12 : 0
            active: stage.listOpen
            activeColor: Qt.lighter(stage.accent, cfg.musicPlayer.accentLighten)
            path: "M4 10.5c-.83 0-1.5.67-1.5 1.5s.67 1.5 1.5 1.5 1.5-.67 1.5-1.5-.67-1.5-1.5-1.5zm0-6c-.83 0-1.5.67-1.5 1.5S3.17 7.5 4 7.5 5.5 6.83 5.5 6 4.83 4.5 4 4.5zm0 12c-.83 0-1.5.68-1.5 1.5s.68 1.5 1.5 1.5 1.5-.68 1.5-1.5-.67-1.5-1.5-1.5zM7 19h14v-2H7v2zm0-6h14v-2H7v2zm0-8v2h14V5H7z"
            onClicked: stage.listOpen ? stage.closeList() : stage.openList()
        }
        IconButton {
            id: shuf
            anchors {
                right: durT.left
                rightMargin: cfg.musicPlayer.controlRightMargin
                verticalCenter: parent.verticalCenter
            }
            visible: stage.backend.canShuffle
            width: visible ? cfg.musicPlayer.controlSize + 12 : 0
            active: stage.backend.shuffle
            activeColor: Qt.lighter(stage.accent, cfg.musicPlayer.accentLighten)
            path: "M17 3h4v4l-1.5-1.5-4.3 4.3-1.4-1.4 4.3-4.3zM3 6h4.6l9.9 12H21v2h-4.5L6.6 8H3zm13.8 7.6 1.4-1.4 3.3 3.3V21h-4l1.5-1.5z"
            onClicked: stage.backend.toggleShuffle()
        }
        Text {
            id: durT
            anchors {
                right: parent.right
                verticalCenter: parent.verticalCenter
            }
            width: cfg.musicPlayer.controlButtonWidth
            horizontalAlignment: Text.AlignRight
            text: stage.fmt(stage.backend.duration)
            color: stage.bone
            opacity: Appearance.stateOpacity.soft
            font.family: cfg.musicPlayer.bodyFont
            font.pixelSize: Appearance.typography.meta.size
        }
    }

    Rectangle {
        id: scrim
        anchors.fill: parent
        color: Qt.rgba(colors.shadow.r, colors.shadow.g, colors.shadow.b, Appearance.stateOpacity.soft)
        opacity: stage.listOpen ? 1 : 0
        visible: opacity > 0
        Behavior on opacity {
            NumberAnimation {
                duration: ComponentMaterial3Anim.presets.standard.duration
                easing.type: ComponentMaterial3Anim.presets.standard.easing
            }
        }
        MouseArea {
            anchors.fill: parent
            onClicked: stage.closeList()
        }
    }

    Rectangle {
        id: panel
        anchors.centerIn: parent
        width: Math.min(stage.width * cfg.musicPlayer.listWidthRatio, cfg.musicPlayer.listMaxWidth)
        height: stage.height * 0.78
        radius: cfg.musicPlayer.cardInnerRadius
        color: Qt.rgba(colors.surface.r, colors.surface.g, colors.surface.b, stage.page === "list" ? Appearance.opacity : 1)
        border.width: Appearance.border.standard
        border.color: Qt.rgba(stage.bone.r, stage.bone.g, stage.bone.b, Appearance.stateOpacity.focus)
        opacity: stage.listOpen ? 1 : 0
        scale: stage.listOpen ? 1 : 0.96
        visible: opacity > 0
        Behavior on opacity {
            NumberAnimation {
                duration: ComponentMaterial3Anim.presets.standard.duration
                easing.type: ComponentMaterial3Anim.presets.standard.easing
            }
        }
        Behavior on scale {
            NumberAnimation {
                duration: ComponentMaterial3Anim.presets.emphasized.duration
                easing.type: ComponentMaterial3Anim.presets.quick.easing
            }
        }

        MouseArea {
            anchors.fill: parent
        }

        Loader {
            anchors {
                fill: parent
                margins: cfg.musicPlayer.listMargin
            }
            active: stage.listOpen && stage.page === "tags"
            sourceComponent: ModuleTrackEditor {
                path: stage.editPath
                accent: stage.accent
                onDone: stage.backToList()
            }
        }
        Loader {
            anchors {
                fill: parent
                margins: cfg.musicPlayer.listMargin
            }
            active: stage.listOpen && stage.page === "lyrics"
            sourceComponent: ModuleLyricsEditor {
                path: stage.editPath
                accent: stage.accent
                onDone: stage.backToList()
            }
        }

        ColumnLayout {
            visible: stage.page === "list"
            anchors {
                fill: parent
                margins: cfg.musicPlayer.listMargin
            }
            spacing: Appearance.space.normal

            SongSearch {
                id: search
                Layout.fillWidth: true
                accent: stage.accent
                icon: "\uDB80\uDF49"
                placeholder: "Search songs..."
                actionIcon: "\uDB81\uDC50"
                busy: ServiceMusic.scanning
                onAction: ServiceMusic.refresh()
                onTextEdited: text => ServiceMusic.setQuery(text)
                onUp: stage.moveSelection(-1)
                onDown: stage.moveSelection(1)
                onEscapePressed: stage.closeList()
                onAccepted: if (stage.results.length > 0)
                    stage.pickTrack(stage.results[Math.min(stage.selected, stage.results.length - 1)].index)
            }

            Text {
                Layout.leftMargin: cfg.musicPlayer.listLeftMargin
                text: stage.results.length + (stage.results.length === 1 ? " song" : " songs")
                color: stage.bone
                opacity: Appearance.stateOpacity.scrimStrong
                font.family: cfg.musicPlayer.bodyFont
                font.pixelSize: Appearance.typography.captionLarge.size
            }

            ListView {
                id: songList
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: cfg.musicPlayer.listSpacing
                boundsBehavior: Flickable.StopAtBounds
                model: stage.results
                interactive: stage.dragFrom < 0
                onContentYChanged: stage.menuTrack = null

                // Scrolls while a dragged row is held near the top or bottom edge.
                Timer {
                    interval: 16
                    repeat: true
                    running: stage.dragFrom >= 0 && (stage.dragY < 40 || stage.dragY > songList.height - 40)
                    onTriggered: {
                        const min = songList.originY;
                        const max = min + Math.max(0, songList.contentHeight - songList.height);
                        songList.contentY = Math.max(min, Math.min(max, songList.contentY + (stage.dragY < 40 ? -9 : 9)));
                        stage.dragMove(stage.dragY);
                    }
                }

                // Insertion line showing where the row will land.
                Rectangle {
                    parent: songList
                    z: 2
                    visible: stage.dragFrom >= 0 && stage.dragTo !== stage.dragFrom
                    width: songList.width
                    height: 3
                    radius: 2
                    color: Qt.lighter(stage.accent, cfg.musicPlayer.accentLighten)
                    y: (stage.dragTo + (stage.dragTo > stage.dragFrom ? 1 : 0)) * (cfg.musicPlayer.listRowHeight + cfg.musicPlayer.listSpacing) - (songList.contentY - songList.originY) - cfg.musicPlayer.listSpacing / 2 - 1
                }

                delegate: Rectangle {
                    id: row
                    required property var modelData
                    required property int index
                    readonly property bool current: modelData.index === stage.backend.currentIndex
                    readonly property bool selected: index === stage.selected

                    width: songList.width
                    opacity: stage.dragFrom === index ? 0.45 : 1
                    HoverHandler {
                        id: rowHover
                    }
                    height: cfg.musicPlayer.listRowHeight
                    radius: cfg.musicPlayer.listRowRadius
                    color: current ? Qt.rgba(stage.accent.r, stage.accent.g, stage.accent.b, Appearance.stateOpacity.hoverStrong) : (selected ? Qt.rgba(stage.bone.r, stage.bone.g, stage.bone.b, Appearance.stateOpacity.highlight) : "transparent")
                    border.width: selected ? 1 : 0
                    border.color: Qt.rgba(stage.accent.r, stage.accent.g, stage.accent.b, Appearance.stateOpacity.focusRing)

                    RowLayout {
                        anchors {
                            fill: parent
                            leftMargin: cfg.musicPlayer.rowLeftMargin + 22
                            rightMargin: cfg.musicPlayer.rowRightMargin + 30
                        }
                        spacing: Appearance.space.normal

                        ClippingRectangle {
                            Layout.preferredWidth: cfg.musicPlayer.controlIconBox
                            Layout.preferredHeight: cfg.musicPlayer.controlIconBox
                            radius: cfg.musicPlayer.controlIconRadius
                            color: Qt.darker(stage.bone, cfg.musicPlayer.shadowDarken)
                            Image {
                                anchors.fill: parent
                                source: row.modelData.cover
                                sourceSize: Qt.size(76, 76)
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                            }
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: Appearance.space.micro
                            Text {
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                                text: row.modelData.title
                                color: row.current ? Qt.lighter(stage.accent, cfg.musicPlayer.accentLightenStrong) : stage.bone
                                font.family: cfg.musicPlayer.titleFont
                                font.pixelSize: Appearance.typography.bodyLarge.size
                                font.weight: Font.Medium
                            }
                            Text {
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                                text: row.modelData.artist
                                color: stage.bone
                                opacity: Appearance.stateOpacity.muted
                                font.family: cfg.musicPlayer.bodyFont
                                font.pixelSize: Appearance.typography.labelMedium.size
                                font.weight: Font.Light
                            }
                        }
                    }

                    MouseArea {
                        id: rowMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onPositionChanged: ServiceMusic.setSelected(row.index)
                        onClicked: stage.pickTrack(row.modelData.index)
                    }

                    // Drag handle: reordering only makes sense on the unfiltered queue.
                    Item {
                        width: cfg.musicPlayer.rowLeftMargin + 22
                        height: parent.height
                        visible: !stage.query
                        Text {
                            anchors.centerIn: parent
                            text: "\uDB80\uDDDD"
                            font.family: Appearance.materialIconFont
                            font.pixelSize: Appearance.typography.mediumTitle.size
                            color: stage.bone
                            opacity: rowHover.hovered || row.selected ? 0.55 : 0
                        }
                        MouseArea {
                            anchors.fill: parent
                            preventStealing: true
                            cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                            onPressed: mouse => {
                                stage.menuTrack = null;
                                stage.dragFrom = row.index;
                                stage.dragMove(mapToItem(songList, mouse.x, mouse.y).y);
                            }
                            onPositionChanged: mouse => stage.dragMove(mapToItem(songList, mouse.x, mouse.y).y)
                            onReleased: stage.drop()
                            onCanceled: stage.dragFrom = -1
                        }
                    }

                    Rectangle {
                        anchors {
                            right: parent.right
                            rightMargin: 8
                            verticalCenter: parent.verticalCenter
                        }
                        width: 32
                        height: 32
                        radius: 16
                        visible: (rowHover.hovered || row.selected) && stage.dragFrom < 0
                        color: Qt.rgba(stage.bone.r, stage.bone.g, stage.bone.b, dotsArea.containsMouse ? Appearance.stateOpacity.hover : 0)
                        Text {
                            anchors.centerIn: parent
                            text: "\uDB80\uDDD9"
                            font.family: Appearance.materialIconFont
                            font.pixelSize: Appearance.typography.mediumTitle.size
                            color: stage.bone
                        }
                        MouseArea {
                            id: dotsArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: stage.openMenu(row.modelData, parent)
                        }
                    }
                }
            }
        }

        // Row menu. The area behind it closes it on any outside click.
        MouseArea {
            anchors.fill: parent
            visible: stage.menuTrack !== null
            onClicked: stage.menuTrack = null
        }
        Rectangle {
            visible: stage.menuTrack !== null
            anchors {
                right: parent.right
                rightMargin: cfg.musicPlayer.listMargin + 8
            }
            y: Math.min(stage.menuY + 4, panel.height - height - 8)
            width: 190
            height: menuColumn.height + 12
            radius: cfg.musicPlayer.listRowRadius
            color: colors.surface
            border.width: Appearance.border.standard
            border.color: Qt.rgba(stage.bone.r, stage.bone.g, stage.bone.b, Appearance.stateOpacity.focus)
            Column {
                id: menuColumn
                x: 6
                y: 6
                width: parent.width - 12
                Repeater {
                    model: [{ label: "Edit tags", page: "tags" }, { label: "Lyrics", page: "lyrics" }]
                    Rectangle {
                        required property var modelData
                        width: menuColumn.width
                        height: 40
                        radius: cfg.musicPlayer.controlIconRadius
                        color: Qt.rgba(stage.accent.r, stage.accent.g, stage.accent.b, entry.containsMouse ? Appearance.stateOpacity.hoverStrong : 0)
                        Text {
                            x: 12
                            anchors.verticalCenter: parent.verticalCenter
                            text: parent.modelData.label
                            color: stage.bone
                            font.family: cfg.musicPlayer.bodyFont
                            font.pixelSize: Appearance.typography.bodyLarge.size
                        }
                        MouseArea {
                            id: entry
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: stage.showPage(parent.modelData.page)
                        }
                    }
                }
            }
        }
    }
}
