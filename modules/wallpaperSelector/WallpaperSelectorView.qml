pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Widgets
import "../.."

// The selected wallpaper fills the screen, at its original quality. The colors of everything here are the colors that
// wallpaper would give the shell (a preview: nothing is applied until Enter). Wallpapers with more than one source
// color show them as options, and while the options are being chosen, a small imitation of the shell shows them.
FocusScope {
    id: view

    readonly property var cfg: Config

    property bool shown: false

    signal closeRequested

    readonly property var thumbs: ServiceWallpaperThumbs
    readonly property var selector: ServiceWallpaperSelector
    readonly property real u: Math.max(0.6, height / 1080)

    readonly property var items: ServiceWallpapers.items
    readonly property var current: selector.currentItem
    readonly property var variants: selector.variants

    // The colors of the selected wallpaper (or of the option the mouse is over), until they are known: the real ones
    readonly property var previewColors: selector.previewColors

    // Choosing between the source colors: the shell imitation is shown instead of the carousel
    readonly property bool shellPreview: selector.shellPreview

    // The colors of this window: they fade to the previewed ones
    component PaletteState: QtObject {
        id: ps
        property var source: null
        property var fallback: null
        function pick(n) {
            const f = ps.fallback;
            if (!f)
                return "transparent";
            const v = ps.source ? ps.source[n] || ps.source[ServiceColors.sourceKey(n)] : null;
            return v || f[n];
        }
        property color background: pick("background")
        property color surface: pick("surface")
        property color surfaceContainer: pick("surfaceContainer")
        property color surfaceContainerLow: pick("surfaceContainerLow")
        property color surfaceContainerHigh: pick("surfaceContainerHigh")
        property color surfaceContainerHighest: pick("surfaceContainerHighest")
        property color primary: pick("primary")
        property color primaryContent: pick("primaryContent")
        property color secondary: pick("secondary")
        property color tertiary: pick("tertiary")
        property color error: pick("error")
        property color errorContainer: pick("errorContainer")
        property color surfaceContent: pick("surfaceContent")
        property color surfaceVariantContent: pick("surfaceVariantContent")
        property color outline: pick("outline")
        property color outlineVariant: pick("outlineVariant")
        property color shadow: pick("shadow")
        property color surfaceDim: pick("surfaceDim")
        property color surfaceVariant: pick("surfaceVariant")
        Behavior on background {
            ColorAnimation {
                duration: ComponentMaterial3Anim.feature.wallpaperPreview
                easing.type: ComponentMaterial3Anim.presets.crossfade.easing
            }
        }
        Behavior on surface {
            ColorAnimation {
                duration: ComponentMaterial3Anim.feature.wallpaperPreview
                easing.type: ComponentMaterial3Anim.presets.crossfade.easing
            }
        }
        Behavior on surfaceContainer {
            ColorAnimation {
                duration: ComponentMaterial3Anim.feature.wallpaperPreview
                easing.type: ComponentMaterial3Anim.presets.crossfade.easing
            }
        }
        Behavior on surfaceContainerLow {
            ColorAnimation {
                duration: ComponentMaterial3Anim.feature.wallpaperPreview
                easing.type: ComponentMaterial3Anim.presets.crossfade.easing
            }
        }
        Behavior on surfaceContainerHigh {
            ColorAnimation {
                duration: ComponentMaterial3Anim.feature.wallpaperPreview
                easing.type: ComponentMaterial3Anim.presets.crossfade.easing
            }
        }
        Behavior on surfaceContainerHighest {
            ColorAnimation {
                duration: ComponentMaterial3Anim.feature.wallpaperPreview
                easing.type: ComponentMaterial3Anim.presets.crossfade.easing
            }
        }
        Behavior on primary {
            ColorAnimation {
                duration: ComponentMaterial3Anim.feature.wallpaperPreview
                easing.type: ComponentMaterial3Anim.presets.crossfade.easing
            }
        }
        Behavior on primaryContent {
            ColorAnimation {
                duration: ComponentMaterial3Anim.feature.wallpaperPreview
                easing.type: ComponentMaterial3Anim.presets.crossfade.easing
            }
        }
        Behavior on secondary {
            ColorAnimation {
                duration: ComponentMaterial3Anim.feature.wallpaperPreview
                easing.type: ComponentMaterial3Anim.presets.crossfade.easing
            }
        }
        Behavior on tertiary {
            ColorAnimation {
                duration: ComponentMaterial3Anim.feature.wallpaperPreview
                easing.type: ComponentMaterial3Anim.presets.crossfade.easing
            }
        }
        Behavior on error {
            ColorAnimation {
                duration: ComponentMaterial3Anim.feature.wallpaperPreview
                easing.type: ComponentMaterial3Anim.presets.crossfade.easing
            }
        }
        Behavior on errorContainer {
            ColorAnimation {
                duration: ComponentMaterial3Anim.feature.wallpaperPreview
                easing.type: ComponentMaterial3Anim.presets.crossfade.easing
            }
        }
        Behavior on surfaceContent {
            ColorAnimation {
                duration: ComponentMaterial3Anim.feature.wallpaperPreview
                easing.type: ComponentMaterial3Anim.presets.crossfade.easing
            }
        }
        Behavior on surfaceVariantContent {
            ColorAnimation {
                duration: ComponentMaterial3Anim.feature.wallpaperPreview
                easing.type: ComponentMaterial3Anim.presets.crossfade.easing
            }
        }
        Behavior on outline {
            ColorAnimation {
                duration: ComponentMaterial3Anim.feature.wallpaperPreview
                easing.type: ComponentMaterial3Anim.presets.crossfade.easing
            }
        }
        Behavior on outlineVariant {
            ColorAnimation {
                duration: ComponentMaterial3Anim.feature.wallpaperPreview
                easing.type: ComponentMaterial3Anim.presets.crossfade.easing
            }
        }
        Behavior on shadow {
            ColorAnimation {
                duration: ComponentMaterial3Anim.feature.wallpaperPreview
                easing.type: ComponentMaterial3Anim.presets.crossfade.easing
            }
        }
        Behavior on surfaceDim {
            ColorAnimation {
                duration: ComponentMaterial3Anim.feature.wallpaperPreview
                easing.type: ComponentMaterial3Anim.presets.crossfade.easing
            }
        }
        Behavior on surfaceVariant {
            ColorAnimation {
                duration: ComponentMaterial3Anim.feature.wallpaperPreview
                easing.type: ComponentMaterial3Anim.presets.crossfade.easing
            }
        }
    }
    PaletteState {
        id: pal
        source: view.previewColors
        fallback: ServiceColors
    }

    function alpha(c, a) {
        return Qt.rgba(c.r, c.g, c.b, a);
    }
    function prettyName(n) {
        return n.replace(/\.[^.]+$/, "");
    }

    property bool confirmingDelete: false
    property string deleteName: ""
    property bool restoringAfterDelete: false
    property real savedCarouselX: 0

    function askDelete() {
        if (!selector.currentPath || !view.current || view.shellPreview)
            return;
        view.deleteName = view.prettyName(view.current.name);
        view.confirmingDelete = true;
    }
    function confirmDelete() {
        if (!view.confirmingDelete)
            return;
        view.confirmingDelete = false;
        view.savedCarouselX = list.contentX;
        view.restoringAfterDelete = true;
        carouselGuard.start();
        selector.deleteCurrent();
    }

    focus: true
    opacity: shown ? 1 : 0

    // The carousel keeps its native StrictlyEnforceRange layout. Only while a
    // deletion rebuilds the model do we pin its scroll position back.
    function restoreCarouselAfterDelete() {
        list.currentIndex = selector.selected;
        list.contentX = view.savedCarouselX;
    }

    Timer {
        id: carouselGuard
        interval: Config.timing.fastDebounce
        onTriggered: view.restoringAfterDelete = false
    }

    onShownChanged: {
        view.restoringAfterDelete = false;
        if (shown)
            forceActiveFocus();
    }

    Connections {
        target: selector
        function onSelectedChanged() {
            if (!view.restoringAfterDelete)
                list.currentIndex = selector.selected;
        }
    }

    Connections {
        target: ServiceWallpapers
        function onItemsChanged() {
            if (view.restoringAfterDelete)
                Qt.callLater(view.restoreCarouselAfterDelete);
        }
    }

    Keys.onPressed: event => {
        const k = event.key;
        if (view.confirmingDelete) {
            if (k === Qt.Key_Return || k === Qt.Key_Enter)
                view.confirmDelete();
            else if (k === Qt.Key_Escape)
                view.confirmingDelete = false;
            event.accepted = true;
            return;
        }
        // With no confirmation open, Escape always leaves the picker, even if
        // the source-color row or a search query is active.
        if (k === Qt.Key_Escape) {
            if (selector.optionsFocus) {
                selector.setVariant(0);
                selector.setOptionsFocus(false);
            }
            closeRequested();
            event.accepted = true;
            return;
        }
        if (selector.optionsFocus) {
            switch (k) {
            case Qt.Key_Left:
                selector.moveVariant(-1);
                break;
            case Qt.Key_Right:
                selector.moveVariant(1);
                break;
            case Qt.Key_Down:
            case Qt.Key_Tab:
                selector.setOptionsFocus(false);
                break;
            case Qt.Key_Return:
            case Qt.Key_Enter:
                selector.applyCurrent();
                break;
            default:
                return;
            }
            event.accepted = true;
            return;
        }
        switch (k) {
        case Qt.Key_Left:
            selector.move(-1);
            break;
        case Qt.Key_Right:
            selector.move(1);
            break;
        case Qt.Key_PageUp:
            selector.move(-5);
            break;
        case Qt.Key_PageDown:
            selector.move(5);
            break;
        case Qt.Key_Home:
            selector.select(0);
            break;
        case Qt.Key_End:
            selector.select(view.items.length - 1);
            break;
        case Qt.Key_Up:
        case Qt.Key_Tab:
            if (variants.length > 0)
                selector.setOptionsFocus(true);
            break;
        case Qt.Key_Return:
        case Qt.Key_Enter:
            selector.applyCurrent();
            break;
        case Qt.Key_Backspace:
            selector.setQuery(selector.query.slice(0, -1));
            break;
        case Qt.Key_Delete:
            view.askDelete();
            break;
        default:
            {
                const t = event.text;
                if (t.length === 1 && t.charCodeAt(0) >= 32 && t.charCodeAt(0) !== 127 && !(event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier)))
                    selector.setQuery(selector.query + t);
                else
                    return;
            }
        }
        event.accepted = true;
    }

    // ---------- The wallpaper, original quality ----------
    // One asynchronous full-size image (two crossfading layers), not a Repeater
    // over every file. Decoding never blocks the shell and only the selection
    // and its neighbours are ever loaded.
    Rectangle {
        anchors.fill: parent
        color: pal.surface
    }

    ModuleWallpaperBackdrop {
        anchors.fill: parent
        model: view.items
        selected: selector.selected
        active: view.shown
    }

    // The previewed colors tint the screen: darker at the top and (for the carousel) at the bottom
    property real dim: shellPreview ? 0.25 : 1
    Behavior on dim {
        NumberAnimation {
            duration: ComponentMaterial3Anim.presets.emphasized.duration
            easing.type: ComponentMaterial3Anim.presets.emphasized.easing
        }
    }
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop {
                position: 0.0
                color: view.alpha(pal.surface, 0.40 * view.dim)
            }
            GradientStop {
                position: 0.35
                color: view.alpha(pal.surface, 0.0)
            }
            GradientStop {
                position: 0.55
                color: view.alpha(pal.surface, 0.30 * view.dim)
            }
            GradientStop {
                position: 1.0
                color: view.alpha(pal.surface, 0.95 * view.dim)
            }
        }
    }

    // ---------- The shell, with the previewed colors (while the source colors are chosen) ----------
    ModuleShellPreview {
        anchors.fill: parent
        theme: pal
        u: view.u
        opacity: view.shellPreview ? 1 : 0
        visible: opacity > 0
        Behavior on opacity {
            NumberAnimation {
                duration: ComponentMaterial3Anim.presets.spatial.duration
                easing.type: ComponentMaterial3Anim.presets.spatial.easing
            }
        }
    }

    // ---------- Search: only there while something is typed ----------
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        y: cfg.wallpaperSelector.previewHeaderY * view.u
        width: queryRow.implicitWidth + 64 * view.u
        height: cfg.wallpaperSelector.searchBarHeight * view.u
        radius: height / 2
        color: view.alpha(pal.surfaceContainerHigh, Appearance.stateOpacity.surfaceStrong)
        border.width: Appearance.border.standard
        border.color: view.alpha(pal.primary, Appearance.stateOpacity.scrimStrong)
        opacity: selector.query !== "" && !view.shellPreview ? 1 : 0
        scale: selector.query !== "" ? 1 : 0.9
        visible: opacity > 0
        Behavior on opacity {
            NumberAnimation {
                duration: ComponentMaterial3Anim.presets.micro.duration
                easing.type: ComponentMaterial3Anim.presets.micro.easing
            }
        }
        Behavior on scale {
            NumberAnimation {
                duration: ComponentMaterial3Anim.presets.standard.duration
                easing.type: ComponentMaterial3Anim.presets.quick.easing
            }
        }

        Row {
            id: queryRow
            anchors.centerIn: parent
            spacing: cfg.wallpaperSelector.searchSpacing * view.u

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "\uDB80\uDF49"
                font.family: Appearance.materialIconFont
                font.pixelSize: Appearance.typography.titleLarge.size * view.u
                color: pal.primary
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: selector.query
                font.family: Appearance.fontFamily
                font.pixelSize: Appearance.typography.titleLarge.size * view.u
                color: pal.surfaceContent
            }
        }
    }

    // ---------- Name and colors ----------
    Column {
        id: info
        anchors {
            left: parent.left
            leftMargin: cfg.wallpaperSelector.previewInfoLeftMargin * view.u
            bottom: list.top
            bottomMargin: cfg.wallpaperSelector.previewInfoBottomMargin * view.u
        }
        spacing: cfg.wallpaperSelector.headerSpacing * view.u
        opacity: view.shellPreview ? 0 : 1
        visible: view.current !== null && opacity > 0
        Behavior on opacity {
            NumberAnimation {
                duration: ComponentMaterial3Anim.presets.standard.duration
                easing.type: ComponentMaterial3Anim.presets.standard.easing
            }
        }

        Text {
            text: view.current ? view.prettyName(view.current.name) : ""
            font.family: Appearance.fontFamily
            font.pixelSize: Appearance.typography.selectorTitle.size * view.u
            font.weight: Font.DemiBold
            color: pal.surfaceContent
            elide: Text.ElideRight
            width: Math.min(implicitWidth, Math.max(1, view.width - cfg.wallpaperSelector.previewInfoLeftMargin * view.u - cfg.wallpaperSelector.swatchSize * view.u))
        }

        Row {
            spacing: cfg.wallpaperSelector.filterSpacing * view.u

            Repeater {
                model: ["primary", "secondary", "tertiary", "surfaceContainerHighest", "surfaceContent"]

                delegate: Rectangle {
                    required property string modelData
                    width: cfg.wallpaperSelector.swatchSize * view.u
                    height: width
                    radius: width / 2
                    color: pal[modelData]
                    border.width: cfg.wallpaperSelector.searchBorderWidth
                    border.color: view.alpha(pal.surfaceContent, Appearance.stateOpacity.occupied)
                }
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                leftPadding: 8 * view.u
                text: (selector.selected + 1) + " / " + view.items.length
                font.family: Appearance.fontFamily
                font.pixelSize: Appearance.typography.bodyLarge.size * view.u
                color: pal.surfaceVariantContent
            }
        }
    }

    // The source colors of the wallpaper: hovering one previews it, clicking one applies it.
    // Next to the carousel on the right; at the bottom in the middle while the shell imitation is shown.
    Row {
        id: options
        x: view.shellPreview ? (view.width - width) / 2 : view.width - width - 84 * view.u
        y: view.shellPreview ? view.height - height - 64 * view.u : list.y - height - 30 * view.u
        spacing: cfg.wallpaperSelector.searchSpacing * view.u
        visible: view.variants.length > 0
        Behavior on x {
            NumberAnimation {
                duration: ComponentMaterial3Anim.presets.spatial.duration
                easing.type: ComponentMaterial3Anim.presets.quick.easing
            }
        }
        Behavior on y {
            NumberAnimation {
                duration: ComponentMaterial3Anim.presets.spatial.duration
                easing.type: ComponentMaterial3Anim.presets.quick.easing
            }
        }

        Repeater {
            model: view.variants

            delegate: Rectangle {
                id: opt
                required property var modelData
                readonly property bool active: modelData.index === selector.variant
                readonly property bool focused: selector.optionsFocus && active

                width: cfg.wallpaperSelector.optionWidth * view.u
                height: cfg.wallpaperSelector.optionHeight * view.u
                radius: height / 2
                color: view.alpha(pal.surfaceContainerHigh, Appearance.stateOpacity.surfaceHigh)
                border.width: focused ? 3 : (active ? 2 : 1)
                border.color: focused ? pal.surfaceContent : (active ? pal.primary : view.alpha(pal.outlineVariant, Appearance.stateOpacity.focusRing))
                scale: focused || optMouse.containsMouse ? 1.08 : 1
                Behavior on scale {
                    NumberAnimation {
                        duration: ComponentMaterial3Anim.presets.micro.duration
                        easing.type: ComponentMaterial3Anim.presets.quick.easing
                    }
                }

                Row {
                    anchors.centerIn: parent
                    spacing: cfg.wallpaperSelector.optionOverlap * view.u

                    Repeater {
                        model: ["primary", "secondary", "tertiary"]
                        delegate: Rectangle {
                            required property string modelData
                            width: cfg.wallpaperSelector.optionIconSize * view.u
                            height: width
                            radius: width / 2
                            color: opt.modelData.colors[modelData]
                            border.width: cfg.wallpaperSelector.optionBorderWidth
                            border.color: view.alpha(pal.surfaceContainerHigh, 1)
                        }
                    }
                }

                MouseArea {
                    id: optMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onEntered: selector.setHoverVariant(opt.modelData.index)
                    onExited: selector.setHoverVariant(-1)
                    onClicked: {
                        selector.setVariant(opt.modelData.index);
                        selector.applyCurrent();
                    }
                }
            }
        }
    }

    // ---------- The carousel ----------
    readonly property real thumbW: Math.round(width * 0.14)
    readonly property real thumbH: Math.round(thumbW * 9 / 16)

    ListView {
        id: list
        anchors {
            left: parent.left
            right: parent.right
            bottom: parent.bottom
            bottomMargin: cfg.wallpaperSelector.previewBottomMargin * view.u
        }
        height: view.thumbH * 1.35
        orientation: ListView.Horizontal
        interactive: false
        spacing: cfg.wallpaperSelector.spacing * view.u
        model: view.items
        currentIndex: 0 // set from selector.selected: never bound, so nothing can break the link
        highlightRangeMode: ListView.StrictlyEnforceRange
        preferredHighlightBegin: (width - view.thumbW) / 2
        preferredHighlightEnd: (width + view.thumbW) / 2
        highlightMoveDuration: cfg.wallpaperSelector.carouselMoveDurationMs
        cacheBuffer: 4000 // the thumbnails next to the visible ones stay loaded: nothing reloads while scrolling
        opacity: view.shellPreview ? 0 : 1
        visible: opacity > 0
        Behavior on opacity {
            NumberAnimation {
                duration: ComponentMaterial3Anim.presets.standard.duration
                easing.type: ComponentMaterial3Anim.presets.standard.easing
            }
        }

        WheelHandler {
            onWheel: event => selector.move((event.angleDelta.y + event.angleDelta.x < 0 ? 1 : -1))
        }

        delegate: Item {
            id: cell
            required property var modelData
            required property int index
            readonly property bool current: index === selector.selected

            width: view.thumbW
            height: list.height

            ClippingRectangle {
                id: card
                anchors.centerIn: parent
                width: view.thumbW
                height: view.thumbH
                radius: cfg.wallpaperSelector.thumbnailRadius + 6 * view.u
                color: pal.surfaceContainerHigh
                scale: cell.current ? 1.16 : 0.94
                opacity: cell.current ? 1 : 0.7
                Behavior on scale {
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

                Image {
                    id: img
                    anchors.fill: parent
                    source: view.thumbs.thumb(cell.modelData.name)
                    fillMode: Image.PreserveAspectCrop
                    sourceSize: Qt.size(view.thumbW * 2, view.thumbH * 2)
                    asynchronous: true
                    mipmap: false
                    opacity: status === Image.Ready ? 1 : 0
                    Behavior on opacity {
                        NumberAnimation {
                            duration: ComponentMaterial3Anim.presets.standard.duration
                            easing.type: ComponentMaterial3Anim.presets.standard.easing
                        }
                    }

                    // A missing/still-being-written thumbnail is not a broken
                    // wallpaper. Only the full-size backdrop decides that.
                    onStatusChanged: {
                        if (status === Image.Ready)
                            view.thumbs.clearFailed(cell.modelData.path);
                    }
                }

                Text {
                    anchors.centerIn: parent
                    visible: view.thumbs.isFailed(cell.modelData.path)
                    text: "Unavailable"
                    font.family: Appearance.fontFamily
                    font.pixelSize: Appearance.typography.bodySmall.size
                    color: pal.surfaceContent
                }

                Rectangle {
                    anchors.fill: parent
                    radius: card.radius
                    color: "transparent"
                    border.width: cell.current ? 3 * view.u : 0
                    border.color: pal.primary
                }
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (cell.current)
                        selector.applyCurrent();
                    else
                        selector.select(cell.index);
                }
            }
        }
    }

    // ---------- Nothing to show ----------
    Text {
        anchors.centerIn: parent
        visible: view.items.length === 0
        text: selector.query !== "" ? "No matches" : "No wallpapers in " + view.thumbs.dir
        font.family: Appearance.fontFamily
        font.pixelSize: Appearance.typography.displayTitle.size * view.u
        color: pal.surfaceContent
    }

    // ---------- Delete confirmation ----------
    Rectangle {
        id: deleteScrim
        z: 9
        anchors.fill: parent
        visible: deleteScrim.opacity > 0 && !view.shellPreview
        color: view.alpha(pal.background, Appearance.stateOpacity.scrimStrong)
        opacity: view.confirmingDelete && !view.shellPreview ? 1 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: ComponentMaterial3Anim.presets.standard.duration
                easing.type: ComponentMaterial3Anim.presets.standard.easing
            }
        }

        MouseArea {
            anchors.fill: parent
            onClicked: view.confirmingDelete = false
        }
    }

    Rectangle {
        id: deleteDialog
        z: 10
        anchors.centerIn: parent
        visible: deleteDialog.opacity > 0 && !view.shellPreview
        width: Math.min(view.width * 0.8, cfg.wallpaperSelector.optionWidth * 6 * view.u)
        height: cfg.wallpaperSelector.searchBarHeight * 3.0 * view.u
        radius: cfg.wallpaperSelector.thumbnailRadius * view.u
        color: view.alpha(pal.surfaceContainerHigh, Appearance.stateOpacity.surfaceStrong)
        border.width: cfg.wallpaperSelector.searchBorderWidth
        border.color: view.alpha(pal.error, Appearance.stateOpacity.accentBorder)
        opacity: view.confirmingDelete && !view.shellPreview ? 1 : 0
        scale: view.confirmingDelete ? 1 : ComponentMaterial3Anim.scale.pressed
        transformOrigin: Item.Center

        Behavior on opacity {
            NumberAnimation {
                duration: ComponentMaterial3Anim.presets.standard.duration
                easing.type: ComponentMaterial3Anim.presets.standard.easing
            }
        }
        Behavior on scale {
            NumberAnimation {
                duration: ComponentMaterial3Anim.presets.emphasized.duration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: ComponentMaterial3Anim.presets.emphasized.curve
            }
        }
        Behavior on border.color {
            ColorAnimation {
                duration: ComponentMaterial3Anim.presets.quick.duration
                easing.type: ComponentMaterial3Anim.presets.standard.easing
            }
        }

        ComponentElevation {
            target: deleteDialog
            radius: deleteDialog.radius
            level: 2
            shadowColor: view.alpha(pal.shadow, Appearance.stateOpacity.scrimStrong)
        }

        Column {
            anchors.centerIn: parent
            spacing: Appearance.space.section * view.u

            Column {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: Appearance.space.tiny * view.u

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "Delete wallpaper?"
                    font.family: Appearance.fontFamily
                    font.pixelSize: Appearance.typography.titleLarge.size * view.u
                    font.weight: Font.DemiBold
                    color: pal.surfaceContent
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: cfg.wallpaperSelector.optionWidth * 2 * view.u
                    text: view.deleteName
                    font.family: Appearance.fontFamily
                    font.pixelSize: Appearance.typography.bodyMedium.size * view.u
                    color: pal.surfaceVariantContent
                    elide: Text.ElideRight
                }
            }

            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: Appearance.space.normal * view.u

                Rectangle {
                    id: deleteCancelButton
                    width: cfg.wallpaperSelector.optionWidth * 1.4 * view.u
                    height: cfg.wallpaperSelector.searchHeight * 1.2 * view.u
                    radius: height / 2
                    scale: deleteCancelArea.pressed ? ComponentMaterial3Anim.scale.pressed : 1
                    transformOrigin: Item.Center
                    color: deleteCancelArea.pressed ? view.alpha(pal.surfaceContainerHighest, Appearance.stateOpacity.pressed) : deleteCancelArea.containsMouse ? view.alpha(pal.surfaceContainerHigh, Appearance.stateOpacity.surfaceStrong) : view.alpha(pal.surfaceContainer, Appearance.stateOpacity.surfaceHigh)

                    Behavior on color {
                        ColorAnimation {
                            duration: ComponentMaterial3Anim.presets.quick.duration
                            easing.type: ComponentMaterial3Anim.presets.standard.easing
                        }
                    }
                    Behavior on scale {
                        NumberAnimation {
                            duration: ComponentMaterial3Anim.presets.micro.duration
                            easing.type: ComponentMaterial3Anim.presets.micro.easing
                        }
                    }

                    Text {
                        anchors.centerIn: parent
                        text: "Cancel"
                        font.family: Appearance.fontFamily
                        font.pixelSize: Appearance.typography.bodyLarge.size * view.u
                        color: pal.surfaceContent
                    }
                    MouseArea {
                        id: deleteCancelArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: view.confirmingDelete = false
                    }
                }

                Rectangle {
                    id: deleteConfirmButton
                    width: cfg.wallpaperSelector.optionWidth * 1.4 * view.u
                    height: cfg.wallpaperSelector.searchHeight * 1.2 * view.u
                    radius: height / 2
                    scale: deleteConfirmArea.pressed ? ComponentMaterial3Anim.scale.pressed : 1
                    transformOrigin: Item.Center
                    color: deleteConfirmArea.pressed ? view.alpha(pal.error, Appearance.stateOpacity.pressedStrong) : deleteConfirmArea.containsMouse ? view.alpha(pal.error, Appearance.stateOpacity.hoverStrong) : view.alpha(pal.error, Appearance.stateOpacity.accentContainer)
                    border.width: cfg.wallpaperSelector.searchBorderWidth
                    border.color: view.alpha(pal.error, deleteConfirmArea.containsMouse ? Appearance.stateOpacity.selectedBorder : Appearance.stateOpacity.accentBorder)

                    Behavior on color {
                        ColorAnimation {
                            duration: ComponentMaterial3Anim.presets.quick.duration
                            easing.type: ComponentMaterial3Anim.presets.standard.easing
                        }
                    }
                    Behavior on border.color {
                        ColorAnimation {
                            duration: ComponentMaterial3Anim.presets.quick.duration
                            easing.type: ComponentMaterial3Anim.presets.standard.easing
                        }
                    }
                    Behavior on scale {
                        NumberAnimation {
                            duration: ComponentMaterial3Anim.presets.micro.duration
                            easing.type: ComponentMaterial3Anim.presets.micro.easing
                        }
                    }

                    Text {
                        anchors.centerIn: parent
                        text: "Delete"
                        font.family: Appearance.fontFamily
                        font.pixelSize: Appearance.typography.bodyLarge.size * view.u
                        font.weight: Font.DemiBold
                        color: pal.error
                    }
                    MouseArea {
                        id: deleteConfirmArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: view.confirmDelete()
                    }
                }
            }
        }
    }
}
