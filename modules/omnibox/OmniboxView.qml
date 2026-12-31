import QtQuick 6.10
import QtQuick.Layouts 6.10

import "../.."

// The omnibox's UI, without a window around it, so it can be embedded in a preview.
// A preview passes `colors: theme` and `interactive: false` to render a candidate
// palette without ever taking focus or launching anything.
//
// One card, three looks, all morphing into each other with the same easing:
//   bare input   compact mode, nothing to show: just the field, solid, no card
//   glass popup  there is something to show: the frame, glow and divider fade in, the
//                field turns translucent and the margins ease in
//   result card  the calculator: the one result is a card of its own, not a list row
Item {
    id: root

    property var colors: ServiceColors
    readonly property var cfg: Config
    readonly property var lcfg: cfg.omnibox
    readonly property var pcfg: Appearance.ui.popup

    property bool interactive: true
    property bool shouldShow: true // the live window overrides this; a preview shows the UI at rest

    property var entries: []
    readonly property string query: root.interactive ? ServicePopupController.query("omnibox") : ""
    readonly property int selectedIndex: root.interactive ? ServicePopupController.selected("omnibox") : 0
    readonly property int focusToken: ServiceOmnibox.focusToken

    // File search clears its results on every keystroke and refills them when fd exits, which
    // made the card collapse and re-expand while typing. While a search is running the
    // previous results stay on screen (slightly dimmed) until the new ones arrive.
    readonly property var filesMode: root.interactive ? ServiceOmnibox.modeById("files") : null
    readonly property bool searching: root.mode === "files" && root.filesMode !== null && (root.filesMode.searching || root.filesMode.pending)
    property var heldEntries: []
    readonly property bool holding: root.searching && root.entries.length === 0 && root.heldEntries.length > 0 && root.query.trim().length > 0
    readonly property var visibleEntries: root.holding ? root.heldEntries : root.entries
    readonly property var filtered: root.visibleEntries // convenient name for embedders supplying the filtered list

    onEntriesChanged: if (root.mode === "files" && entries.length > 0)
        heldEntries = entries
    readonly property var modeMeta: root.interactive ? ServiceOmnibox.modeMeta : ServiceOmnibox.metadataFor("apps")
    readonly property string mode: root.modeMeta.id
    readonly property bool noResults: root.visibleEntries.length === 0
    readonly property bool compactMode: root.modeMeta.compact


    // ---- calculator / data converter: the single result is shown as a result card,
    // not as a list row. While the expression is incomplete the last good result
    // stays up, dimmed, instead of the card flickering away on every keystroke.
    readonly property bool resultCardMode: root.mode === "calc" || root.mode === "data"
    readonly property var calcLive: root.resultCardMode && root.visibleEntries.length > 0 ? root.visibleEntries[0] : null
    property var calcHeld: null
    readonly property var calcShown: root.calcLive ?? root.calcHeld
    readonly property bool calcActive: root.resultCardMode && root.query.trim().length > 0 && root.calcShown !== null
    readonly property bool calcStale: root.calcActive && root.calcLive === null

    // QR result: one inline card, sized from its fields and capped by the same
    // launcher height as every other mode. No separate confirmation popup.
    readonly property bool qrMode: root.interactive && root.mode === "qr"
    readonly property var qrView: root.qrMode ? ServiceQr.view : ({})
    readonly property bool qrActive: root.qrMode && ServiceQr.state === "result"
    readonly property real qrMaxHeight: Math.max(root.lcfg.itemHeight, root.lcfg.height - root.chrome)
    // The card reports its own content height, so the window fits it exactly.
    readonly property real qrCardHeight: Math.min(root.qrMaxHeight, qrPane.naturalHeight)

    // No result yet: waiting for an image, reading one, or a failed read.
    readonly property bool qrStatus: root.qrMode && ServiceQr.state !== "idle" && ServiceQr.state !== "result"
    readonly property real qrStatusHeight: 196
    readonly property string qrPlaceholder: ServiceQr.state === "result" ? "Paste another QR image" : ServiceQr.state === "scanning" ? "Reading image…" : "Paste a QR image"

    // The calculator only says "can't calculate that" once typing has paused, so a half-typed
    // "(2+" doesn't flash an error.
    property bool calcIdle: false

    Timer {
        id: calcIdleTimer

        interval: 450
        onTriggered: root.calcIdle = true
    }

    onCalcLiveChanged: if (calcLive)
        calcHeld = calcLive
    onModeChanged: {
        calcHeld = null;
        heldEntries = [];
        calcIdle = false;
    }
    onQueryChanged: {
        calcIdle = false;
        calcIdleTimer.restart();
        if (query.trim().length === 0) {
            calcHeld = null;
            heldEntries = [];
        }
        if (root.interactive && root.query === "" && searchField.text !== "")
            searchField.clear();
    }

    onShouldShowChanged: {
        if (root.interactive && !root.shouldShow && searchField.text !== "")
            searchField.clear();
    }

    // A search that came back with nothing: say so instead of leaving a bare field.
    readonly property bool emptyState: root.interactive && root.query.trim().length > 0 && root.noResults && !root.calcActive && ((root.mode === "files" && !root.searching) || (root.mode === "calc" && root.calcIdle))

    // Show header for all omnibox modes.
    readonly property bool bodyVisible: root.emptyState || root.qrActive || root.qrStatus || root.calcActive || (!root.resultCardMode && root.visibleEntries.length > 0)
    readonly property bool hasContent: true

    // What the card wants to be, for the window to animate to. Apps is the full launcher;
    // the other modes start as the field alone and grow with the results.
    readonly property real calcCardHeight: lcfg.itemHeight + 4 // the height of one result row
    readonly property real emptyHeight: lcfg.itemHeight + 36
    readonly property real headerHeight: 48
    readonly property real chrome: pcfg.searchHeight + pcfg.contentMargin * 2 + pcfg.contentSpacing + headerHeight + (root.bodyVisible ? (pcfg.contentSeparatorHeight + pcfg.contentInnerSpacing) : 0)
    readonly property real preferredHeight: {
        if (!root.compactMode)
            return lcfg.height;
        if (root.resultCardMode)
            return Math.min(lcfg.height, root.chrome + (root.calcActive ? root.calcCardHeight + Appearance.space.compact : 0));
        if (root.qrActive)
            return Math.min(lcfg.height, root.chrome + root.qrCardHeight);
        if (root.qrStatus)
            return Math.min(lcfg.height, root.chrome + root.qrStatusHeight);
        if (root.emptyState)
            return Math.min(lcfg.height, root.chrome + root.emptyHeight);
        if (root.noResults)
            return root.chrome;
        const rowHeight = lcfg.itemHeight + 4; // matches the result delegate height
        const fit = Math.ceil((lcfg.height - root.chrome + Appearance.space.compact) / (rowHeight + Appearance.space.compact));
        const rows = Math.min(root.visibleEntries.length, lcfg.maxResults, Math.max(1, fit));
        // The card layout has two content gaps, while `chrome` counts one; add the second
        // here. Then give the list an extra `spacing.small` of bottom breathing room so the
        // last/only result is never clipped by the container.
        const listHeight = rows * rowHeight + Appearance.space.compact * (rows - 1) + Appearance.space.compact;
        return Math.min(lcfg.height, root.chrome + root.pcfg.contentSpacing + listHeight);
    }

    signal entryActivated(var entry)
    signal closeRequested

    function closeOmnibox() {
        if (!root.interactive)
            return;
        root.closeRequested();
    }

    function launchEntry(entry) {
        if (!root.interactive)
            return;
        // Direct-action modes have no rows, so an undefined entry still needs
        // to reach the service and trigger the mode's query action.
        root.entryActivated(entry);
    }

    function resetList() {
        appList.positionViewAtIndex(0, ListView.Contain);
    }

    // The directory a file result lives in (or the directory itself for a folder).
    function parentDirectory(entry) {
        const raw = String(entry.openPath ?? "");
        if (raw.length === 0)
            return "";
        const path = raw.endsWith("/") ? raw.slice(0, -1) : raw;
        if (entry.isDirectory)
            return path;
        const slash = path.lastIndexOf("/");
        if (slash > 0)
            return path.slice(0, slash);
        return slash === 0 ? "/" : path;
    }

    function focusInput() {
        if (!root.interactive || !root.shouldShow)
            return;
        searchField.focusInput();
    }

    onFocusTokenChanged: if (root.interactive && root.shouldShow) {
        searchField.clear();
        root.resetList();
        Qt.callLater(() => root.focusInput());
    }

    FocusScope {
        id: panel

        anchors.fill: parent
        focus: root.shouldShow && root.interactive

        // No entry or exit animation here on purpose: the omnibox appears and goes the
        // way the clipboard and emoji popups do. Everything below animates *inside* the
        // card, between its looks.

        Keys.onEscapePressed: function (event) {
            if (!root.interactive)
                return;
            root.closeOmnibox();
            event.accepted = true;
        }

        Keys.onDownPressed: {
            if (!root.interactive)
                return;
            ServicePopupController.move("omnibox", 1, root.visibleEntries.length);
        }

        Keys.onUpPressed: {
            if (!root.interactive)
                return;
            ServicePopupController.move("omnibox", -1, root.visibleEntries.length);
        }

        Keys.onReturnPressed: {
            if (!root.interactive)
                return;
            root.launchEntry(root.visibleEntries[root.selectedIndex]);
        }
        Keys.onEnterPressed: {
            if (!root.interactive)
                return;
            root.launchEntry(root.visibleEntries[root.selectedIndex]);
        }

        ComponentPopupContainer {
            id: card

            anchors.fill: parent
            colors: root.colors

            // The frame, glow and highlight fade in inside the container; the margins and the
            // field's opacity ease the same way, so the field settles into the card instead
            // of snapping 18px inward when the first result arrives.
            contentMargin: root.hasContent ? root.pcfg.contentMargin : 0
            framed: root.hasContent

            Behavior on contentMargin {
                NumberAnimation {
                    duration: ComponentMaterial3Anim.presets.standard.duration
                    easing.type: ComponentMaterial3Anim.presets.standard.easing
                }
            }

            ComponentPopupHeader {
                visible: root.hasContent
                opacity: root.hasContent ? 1 : 0
                Layout.preferredHeight: root.hasContent ? implicitHeight : 0
                icon: root.modeMeta.icon
                title: {
                    const names = ({ apps: "Apps", calc: "Calculator", files: "Files", data: "Converter", web: "Web", terminal: "Terminal", qr: "QR" });
                    return names[root.mode] || ((root.modeMeta.id || "Launcher").charAt(0).toUpperCase() + (root.modeMeta.id || "Launcher").slice(1));
                }
                subtitle: {
                    if (root.searching)
                        return "Searching…";
                    if (root.resultCardMode) {
                        if (root.calcShown)
                            return String(root.calcShown.name ?? "");
                        return root.mode === "data" ? "Type a conversion" : "Type an expression";
                    }
                    if (root.qrMode)
                        return ServiceQr.state === "result" ? "QR result" : "Paste a QR image";
                    if (root.visibleEntries.length > 0)
                        return root.visibleEntries.length + " results";
                    if (root.mode === "files")
                        return "Search files";
                    if (root.mode === "web")
                        return "Search the web";
                    if (root.mode === "terminal")
                        return "Run a command";
                    if (root.mode === "apps")
                        return "Applications";
                    return "Type to search";
                }
                Behavior on opacity { NumberAnimation { duration: ComponentMaterial3Anim.presets.standard.duration; easing.type: ComponentMaterial3Anim.presets.standard.easing } }
            }

            ComponentPopupSearch {
                id: searchField

                colors: root.colors
                enabled: root.interactive
                showRing: root.hasContent
                fieldOpacity: root.hasContent ? pcfg.searchFieldOpacity : cfg.translator.opacity

                Behavior on fieldOpacity {
                    NumberAnimation {
                        duration: ComponentMaterial3Anim.presets.standard.duration
                        easing.type: ComponentMaterial3Anim.presets.standard.easing
                    }
                }

                icon: root.modeMeta.icon
                placeholder: root.qrMode ? root.qrPlaceholder : root.modeMeta.placeholder

                onTabPressed: {
                    if (!root.interactive)
                        return;
                    ServiceOmnibox.cycleMode(false);
                    Qt.callLater(() => searchField.focusInput());
                }

                onBacktabPressed: {
                    if (!root.interactive)
                        return;
                    ServiceOmnibox.cycleMode(true);
                    Qt.callLater(() => searchField.focusInput());
                }

                onPastePressed: {
                    if (!root.interactive)
                        return;
                    if (root.mode === "web")
                        ServiceOmnibox.reverseSearchClipboard();
                    else if (root.mode === "qr")
                        ServiceOmnibox.scanClipboardQr();
                }

                onTextEdited: function (text) {
                    if (!root.interactive)
                        return;
                    ServicePopupController.setQuery("omnibox", text);
                    Qt.callLater(() => appList.positionViewAtIndex(0, ListView.Contain));
                }

                onEscapePressed: {
                    if (!root.interactive)
                        return;
                    root.closeOmnibox();
                }
                onAccepted: {
                    if (!root.interactive)
                        return;
                    root.launchEntry(root.visibleEntries[root.selectedIndex]);
                }
            }

            ComponentPopupContent {
                id: content

                colors: root.colors
                opacity: root.hasContent ? 1 : 0
                visible: opacity > 0

                // The card's height does the reveal; this is the one fade that goes with it.
                Behavior on opacity {
                    NumberAnimation {
                        duration: ComponentMaterial3Anim.presets.standard.duration
                        easing.type: ComponentMaterial3Anim.presets.standard.easing
                    }
                }

                ListView {
                    id: appList

                    Layout.fillWidth: true
                    Layout.fillHeight: !root.noResults && !root.calcActive && !root.qrMode
                    Layout.bottomMargin: Appearance.space.compact
                    visible: !root.noResults && !root.calcActive && !root.qrMode

                    clip: true
                    spacing: Appearance.space.compact

                    // the previous results, waiting for the new ones
                    opacity: root.holding ? Appearance.stateOpacity.soft : 1

                    Behavior on opacity {
                        NumberAnimation {
                            duration: ComponentMaterial3Anim.presets.quick.duration
                            easing.type: ComponentMaterial3Anim.presets.quick.easing
                        }
                    }

                    model: root.visibleEntries
                    currentIndex: root.selectedIndex

                    onCurrentIndexChanged: {
                        if (currentIndex >= 0)
                            positionViewAtIndex(currentIndex, ListView.Contain);
                    }

                    delegate: Rectangle {
                        id: delegateRoot

                        required property var modelData
                        required property int index

                        width: appList.width
                        height: root.lcfg.itemHeight + 4
                        radius: root.lcfg.itemRadius

                        property bool hovered: false

                        color: root.selectedIndex === index ? Qt.rgba(colors.primary.r, colors.primary.g, colors.primary.b, Appearance.stateOpacity.selected) : colors.surfaceContainerHigh

                        border.width: Appearance.border.standard
                        border.color: root.selectedIndex === index ? Qt.rgba(colors.primary.r, colors.primary.g, colors.primary.b, Appearance.stateOpacity.selectedBorder) : Qt.rgba(colors.surfaceContent.r, colors.surfaceContent.g, colors.surfaceContent.b, Appearance.stateOpacity.hover)

                        Behavior on color {
                            ColorAnimation {
                                duration: ComponentMaterial3Anim.presets.quick.duration
                                easing.type: ComponentMaterial3Anim.presets.quick.easing
                            }
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: root.lcfg.padding - 2
                            spacing: root.lcfg.itemSpacing

                            Rectangle {
                                Layout.preferredWidth: root.lcfg.itemIconSize + 4
                                Layout.preferredHeight: root.lcfg.itemIconSize + 4

                                radius: root.lcfg.itemIconRadius + 6
                                color: Qt.rgba(colors.primary.r, colors.primary.g, colors.primary.b, Appearance.stateOpacity.focus)

                                Image {
                                    anchors.centerIn: parent

                                    width: root.lcfg.itemIconSize - 10
                                    height: root.lcfg.itemIconSize - 10
                                    sourceSize: Qt.size(root.lcfg.itemIconSize - 10, root.lcfg.itemIconSize - 10)

                                    visible: !!delegateRoot.modelData.icon
                                    source: delegateRoot.modelData.icon ? "image://icon/" + delegateRoot.modelData.icon : ""
                                    fillMode: Image.PreserveAspectFit
                                }

                                Text {
                                    anchors.centerIn: parent

                                    visible: !delegateRoot.modelData.icon
                                    text: delegateRoot.modelData.glyph ?? "󰣆"
                                    font.family: Appearance.materialIconFont
                                    font.pixelSize: Appearance.font.title
                                    color: colors.primary
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: lcfg.microSpacing

                                Text {
                                    Layout.fillWidth: true

                                    text: delegateRoot.modelData.name ?? "Unknown"
                                    font.family: Appearance.font.family
                                    font.pixelSize: root.lcfg.itemTitleSize
                                    font.weight: Font.Medium
                                    color: colors.surfaceContent
                                    elide: Text.ElideRight
                                }

                                Text {
                                    Layout.fillWidth: true

                                    text: delegateRoot.modelData.comment || delegateRoot.modelData.genericName || delegateRoot.modelData.execString || "Launch"
                                    font.family: Appearance.font.family
                                    font.pixelSize: root.lcfg.itemSubtitleSize
                                    color: colors.surfaceVariantContent
                                    elide: Text.ElideRight
                                }
                            }

                            Text {
                                visible: root.selectedIndex === index

                                text: "󰁔"
                                font.family: Appearance.materialIconFont
                                font.pixelSize: Appearance.font.huge
                                color: colors.primary
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true

                            onEntered: {
                                delegateRoot.hovered = true;
                                ServicePopupController.setSelected("omnibox", delegateRoot.index);
                            }

                            onExited: delegateRoot.hovered = false

                            onClicked: {
                                if (!root.interactive)
                                    return;
                                ServicePopupController.setSelected("omnibox", delegateRoot.index);
                                root.launchEntry(delegateRoot.modelData);
                            }
                        }
                    }
                }

                // ---- calculator result: one row tall, in the look of a selected result row
                Item {
                    id: calcPane

                    Layout.fillWidth: true
                    Layout.fillHeight: root.calcActive
                    Layout.preferredHeight: root.calcActive ? root.calcCardHeight : 0
                    Layout.bottomMargin: root.calcActive ? Appearance.space.compact : 0
                    visible: root.calcActive
                    clip: false

                    Rectangle {
                        id: calcCard

                        width: parent.width
                        height: root.calcCardHeight
                        radius: root.lcfg.itemRadius

                        color: Qt.rgba(colors.primary.r, colors.primary.g, colors.primary.b, Appearance.stateOpacity.selected)
                        border.width: Appearance.border.standard
                        border.color: Qt.rgba(colors.primary.r, colors.primary.g, colors.primary.b, Appearance.stateOpacity.selectedBorder)

                        // dimmed while the expression is incomplete and this is the last good answer
                        opacity: root.calcStale ? Appearance.stateOpacity.muted : 1

                        Behavior on opacity {
                            NumberAnimation {
                                duration: ComponentMaterial3Anim.presets.standard.duration
                                easing.type: ComponentMaterial3Anim.presets.standard.easing
                            }
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: root.lcfg.padding - 2
                            spacing: root.lcfg.itemSpacing

                            Rectangle {
                                Layout.preferredWidth: root.lcfg.itemIconSize + 4
                                Layout.preferredHeight: root.lcfg.itemIconSize + 4
                                Layout.alignment: Qt.AlignVCenter

                                radius: root.lcfg.itemIconRadius + 6
                                color: Qt.rgba(colors.primary.r, colors.primary.g, colors.primary.b, Appearance.stateOpacity.focus)

                                Text {
                                    anchors.centerIn: parent

                                    text: "󰇼"
                                    font.family: Appearance.materialIconFont
                                    font.pixelSize: Appearance.font.title
                                    color: colors.primary
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                Layout.alignment: Qt.AlignVCenter
                                spacing: lcfg.microSpacing

                                Text {
                                    id: calcValue

                                    Layout.fillWidth: true

                                    text: root.calcShown ? root.calcShown.name : ""
                                    font.family: Appearance.font.family
                                    font.pixelSize: root.lcfg.itemTitleSize + 6
                                    font.weight: Font.DemiBold
                                    fontSizeMode: Text.HorizontalFit
                                    minimumPixelSize: root.lcfg.itemTitleSize
                                    color: colors.surfaceContent
                                    transformOrigin: Item.Left

                                    // a quick settle whenever the answer changes
                                    onTextChanged: if (text.length > 0 && !root.calcStale)
                                        valuePop.restart()

                                    NumberAnimation {
                                        id: valuePop

                                        target: calcValue
                                        property: "scale"
                                        from: 0.97
                                        to: 1
                                        duration: ComponentMaterial3Anim.presets.standard.duration
                                        easing.type: ComponentMaterial3Anim.presets.emphasized.easing
                                    }
                                }

                                Text {
                                    Layout.fillWidth: true

                                    text: root.calcShown ? root.calcShown.comment : ""
                                    font.family: Appearance.font.family
                                    font.pixelSize: root.lcfg.itemSubtitleSize
                                    color: colors.surfaceVariantContent
                                    elide: Text.ElideLeft
                                }
                            }

                            // a keycap, not a button: quiet, outlined
                            Rectangle {
                                Layout.alignment: Qt.AlignVCenter
                                Layout.preferredHeight: 24
                                Layout.preferredWidth: copyHint.implicitWidth + 16

                                radius: Appearance.shape.keycap
                                color: "transparent"
                                border.width: Appearance.border.standard
                                border.color: Qt.rgba(colors.surfaceContent.r, colors.surfaceContent.g, colors.surfaceContent.b, Appearance.stateOpacity.border)
                                visible: !root.calcStale

                                RowLayout {
                                    id: copyHint

                                    anchors.centerIn: parent
                                    spacing: Appearance.space.tiny
                                    Text {
                                        text: "󰌑"
                                        font.family: Appearance.materialIconFont
                                        font.pixelSize: root.lcfg.itemSubtitleSize + 1
                                        color: colors.surfaceVariantContent
                                    }

                                    Text {
                                        text: "Copy"
                                        font.family: Appearance.font.family
                                        font.pixelSize: root.lcfg.itemSubtitleSize - 1
                                        color: colors.surfaceVariantContent
                                    }
                                }
                            }
                        }

                        MouseArea {
                            id: calcArea

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: root.calcStale ? Qt.ArrowCursor : Qt.PointingHandCursor

                            onClicked: {
                                if (!root.interactive || !root.calcLive)
                                    return;
                                root.launchEntry(root.calcLive);
                            }
                        }
                    }
                }

                // ---- QR result: the decoded content and its one safe action, inline
                ComponentQrResult {
                    id: qrPane

                    Layout.fillWidth: true
                    Layout.fillHeight: root.qrActive
                    visible: root.qrActive

                    colors: root.colors
                    view: root.qrView
                    maxHeight: root.qrMaxHeight

                    onActivated: root.launchEntry({
                        qrPrimary: true
                    })
                }

                // ---- QR with no result: waiting, reading, or a failed read. The mode's one
                // row stays in the model so Enter still triggers the scan.
                ComponentQrStatus {
                    id: qrStatusPane

                    Layout.fillWidth: true
                    Layout.fillHeight: root.qrStatus
                    visible: root.qrStatus

                    colors: root.colors
                    status: ServiceQr.state
                    message: ServiceQr.message

                    onActivated: root.launchEntry(root.visibleEntries[0])
                }

                // ---- a search that found nothing
                Item {
                    id: emptyPane

                    Layout.fillWidth: true
                    Layout.fillHeight: root.emptyState
                    visible: root.emptyState

                    ColumnLayout {
                        anchors.centerIn: parent
                        width: parent.width - root.pcfg.contentMargin * 2
                        spacing: lcfg.microSpacing

                        Text {
                            Layout.alignment: Qt.AlignHCenter

                            text: root.mode === "calc" ? "󰃬" : "󰦀"
                            font.family: Appearance.materialIconFont
                            font.pixelSize: Appearance.font.huge + 6
                            color: Qt.rgba(colors.surfaceContent.r, colors.surfaceContent.g, colors.surfaceContent.b, Appearance.stateOpacity.border)
                        }

                        Text {
                            Layout.fillWidth: true

                            horizontalAlignment: Text.AlignHCenter
                            text: root.mode === "calc" ? "Can\u2019t calculate that" : "No files found"
                            font.family: Appearance.font.family
                            font.pixelSize: root.lcfg.itemTitleSize
                            font.weight: Font.Medium
                            color: colors.surfaceContent
                        }

                        Text {
                            Layout.fillWidth: true

                            horizontalAlignment: Text.AlignHCenter
                            text: root.mode === "calc" ? "Try something like 2+2*3" : "Nothing matches \u201c" + root.query.trim() + "\u201d"
                            font.family: Appearance.font.family
                            font.pixelSize: root.lcfg.itemSubtitleSize
                            color: colors.surfaceVariantContent
                            elide: Text.ElideMiddle
                        }
                    }
                }
            }

            Text {
                Layout.fillWidth: true
                Layout.fillHeight: true

                visible: root.noResults && !root.compactMode
                text: "No applications matched."
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                font.family: Appearance.font.family
                font.pixelSize: root.lcfg.emptyMessageSize
                color: colors.surfaceVariantContent
            }
        }

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.RightButton

            onClicked: mouse => {
                if (!root.interactive)
                    return;
                if (mouse.button !== Qt.RightButton)
                    return;
                // Files mode: right-clicking a result copies its directory, then closes.
                if (root.mode === "files") {
                    const p = appList.mapFromItem(panel, mouse.x, mouse.y);
                    const idx = appList.indexAt(p.x, p.y);
                    const entry = idx >= 0 ? root.visibleEntries[idx] : null;
                    if (entry && entry.openPath) {
                        ServiceOmnibox.copyText(root.parentDirectory(entry));
                        root.closeOmnibox();
                        return;
                    }
                }
                root.closeOmnibox();
            }
        }
    }
}
