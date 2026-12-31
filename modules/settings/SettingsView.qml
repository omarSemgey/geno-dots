import QtQuick
import QtQuick.Layouts
import QtQuick.Controls

import "../.."
import "SettingsLabels.js" as Labels
import "SettingsCategories.js" as Categories

Item {
    id: root

    readonly property var colors: ServiceColors
    property int page: 0
    property int tabIndex: 0
    property var collapsed: ({})
    property string query: ""
    readonly property var tabs: Categories.pages[page].tabs
    readonly property var currentTab: tabs[tabIndex] ?? null
    // Searching looks through every page.
    readonly property var shownFields: {
        const q = query.trim().toLowerCase();
        const t = currentTab;
        return ServiceSettings.fields.filter(f => q ? `${categoryName(f)} ${label(f)} ${f.path.join(".")}`.toLowerCase().includes(q) : t !== null && Categories.shows(t, f.path.join(".")));
    }

    function open(index) {
        search.clear();
        query = "";
        const item = Categories.pages[index];
        // A row without tabs only folds its children.
        if (item.tabs.length === 0) {
            const next = Object.assign({}, collapsed);
            next[item.title] = !next[item.title];
            collapsed = next;
            return;
        }
        tabIndex = 0;
        page = index;
    }

    function categoryName(field) {
        const found = Categories.home(field.path.join("."));
        return found ? [found.page.title, found.tab.title].filter(x => x).join(" › ") : "";
    }

    // Name without the parts the page already says.
    function shortLabel(field) {
        let name = label(field);
        for (const part of currentTab?.strip ?? [])
            if (name.startsWith(part + " › "))
                name = name.slice(part.length + 3);
        return name.charAt(0).toUpperCase() + name.slice(1);
    }

    function label(field) {
        const path = field.path.join(".");
        return Labels.names[path] ?? path;
    }

    function alpha(c, x) {
        return Qt.rgba(c.r, c.g, c.b, x);
    }

    readonly property alias cardOpacity: card.opacity

    focus: true
    Keys.onEscapePressed: ServiceSettings.close()

    Connections {
        target: ServiceSettings
        function onVisibleChanged() {
            if (!ServiceSettings.visible)
                return;
            search.clear();
            root.query = "";
            Qt.callLater(() => search.focusInput());
        }
    }

    component Label: Text {
        color: root.colors.surfaceContent
        font.family: Appearance.fontFamily
        font.pixelSize: 13
        elide: Text.ElideRight
    }

    // Click outside the card to close.
    MouseArea {
        anchors.fill: parent
        onClicked: ServiceSettings.close()
    }

    // Swallows clicks on the card so they don't close the panel.
    MouseArea {
        anchors.fill: card
    }

    ComponentPopupContainer {
        id: card

        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.max(40, Math.round((parent.height - height) / 2) - 90)
        // Same size and placement as the Systemd popup.
        width: Math.min(parent.width - 120, 1500)
        height: Math.min(parent.height - 80, 940)
        shown: ServiceSettings.visible
        // Only a little see-through, so text behind the panel does not compete with it.
        backgroundOpacity: 0.96

        ComponentPopupHeader {
            icon: "󰒓"
            title: "Settings"
        }

        ComponentPopupSearch {
            id: search
            icon: "󰍉"
            placeholder: "Search all settings"
            trailing: `${root.shownFields.length}`
            onTextEdited: text => root.query = text
            onEscapePressed: ServiceSettings.close()
        }

        Label {
            Layout.fillWidth: true
            visible: text !== ""
            wrapMode: Text.Wrap
            color: root.colors.error
            text: ServiceSettings.error
        }

        RowLayout {
            Layout.fillHeight: true
            spacing: Appearance.space.relaxed

            // Sidebar: categories under their group headings.
            Rectangle {
                Layout.preferredWidth: 220
                Layout.fillHeight: true
                radius: Appearance.shape.card
                color: root.alpha(root.colors.surfaceContainerHighest, 0.28)

                Column {
                    id: sidebar
                    anchors.fill: parent
                    anchors.margins: 8
                    spacing: 2

                    Repeater {
                        model: Categories.pages

                        Column {
                            id: entry
                            required property var modelData
                            required property int index
                            readonly property bool folder: modelData.tabs.length === 0
                            readonly property bool current: root.query === "" && root.page === index
                            width: sidebar.width
                            visible: !(modelData.parent && root.collapsed[modelData.parent])

                            Label {
                                visible: entry.index === 0 || Categories.pages[entry.index - 1].group !== entry.modelData.group
                                leftPadding: 10
                                topPadding: entry.index === 0 ? 4 : 14
                                bottomPadding: 4
                                text: entry.modelData.group
                                color: root.colors.primary
                                font.pixelSize: 15
                                font.bold: true
                            }

                            Rectangle {
                                width: parent.width
                                height: 30
                                radius: height / 2
                                color: entry.current ? root.colors.primary : tabHover.hovered ? root.alpha(root.colors.surfaceContent, Appearance.stateOpacity.hover) : "transparent"

                                HoverHandler {
                                    id: tabHover
                                }

                                Label {
                                    anchors.verticalCenter: parent.verticalCenter
                                    x: entry.modelData.parent ? 36 : 20
                                    text: entry.modelData.title + (entry.folder ? (root.collapsed[entry.modelData.title] ? "  ▸" : "  ▾") : "")
                                    color: entry.current ? root.colors.primaryContent : root.colors.surfaceContent
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: root.open(entry.index)
                                }
                            }
                        }
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: Appearance.space.compact

                Flow {
                    Layout.fillWidth: true
                    visible: root.query === "" && root.tabs.length > 1
                    Layout.bottomMargin: 10
                    spacing: Appearance.space.compact

                    Repeater {
                        model: root.tabs

                        ComponentPopupChip {
                            required property var modelData
                            required property int index
                            label: modelData.title
                            active: root.tabIndex === index
                            onClicked: root.tabIndex = index
                        }
                    }
                }

            ListView {
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: Appearance.space.compact
                boundsBehavior: Flickable.StopAtBounds
                ScrollBar.vertical: ScrollBar {}
                model: root.shownFields
                enabled: ServiceSettings.data !== null

                delegate: Rectangle {
                    id: row
                    required property var modelData
                    readonly property var override: ServiceSettings.override(modelData, ServiceSettings.data)
                    readonly property var current: override ?? modelData.def
                    readonly property string shown: typeof current === "object" ? JSON.stringify(current) : String(current)
                    property string problem: ""

                    function commit(text) {
                        if (text === shown) {
                            problem = "";
                            return;
                        }
                        const result = ServiceSettings.parseInput(modelData, text);
                        problem = result.ok ? "" : result.error;
                        if (result.ok)
                            ServiceSettings.set(modelData, result.value);
                    }

                    function cycle(step) {
                        const list = modelData.options;
                        ServiceSettings.set(modelData, list[(list.indexOf(current) + step + list.length) % list.length]);
                    }

                    width: ListView.view.width
                    implicitHeight: 54
                    radius: Appearance.shape.card
                    color: root.alpha(root.colors.surfaceContainerHighest, rowHover.hovered ? 0.5 : 0.28)
                    border.width: Appearance.border.standard
                    border.color: root.alpha(root.colors.outlineVariant, Appearance.stateOpacity.borderFocus)

                    HoverHandler {
                        id: rowHover
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 14
                        anchors.rightMargin: 10
                        spacing: 10

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2

                            Label {
                                Layout.fillWidth: true
                                text: root.query === "" ? root.shortLabel(row.modelData) : `${root.categoryName(row.modelData)} › ${root.label(row.modelData)}`
                            }

                            Label {
                                Layout.fillWidth: true
                                text: row.problem || row.modelData.description
                                color: row.problem ? root.colors.error : root.colors.surfaceVariantContent
                                font.pixelSize: 11
                            }
                        }

                        // Booleans are a switch, fixed choices cycle on click, everything else is typed.
                        Rectangle {
                            visible: row.modelData.type === "boolean"
                            implicitWidth: 44
                            implicitHeight: 24
                            radius: height / 2
                            color: row.current === true ? root.colors.primary : root.colors.surfaceContainerHighest

                            Rectangle {
                                width: 18
                                height: 18
                                radius: 9
                                y: 3
                                x: row.current === true ? 23 : 3
                                color: row.current === true ? root.colors.primaryContent : root.colors.surfaceContent
                            }

                            MouseArea {
                                anchors.fill: parent
                                onClicked: ServiceSettings.set(row.modelData, row.current !== true)
                            }
                        }

                        Rectangle {
                            visible: row.modelData.type !== "boolean"
                            implicitWidth: 300
                            implicitHeight: 32
                            radius: Appearance.shape.control
                            color: root.alpha(root.colors.surfaceContainerHighest, Appearance.ui.popup.searchFieldOpacity)
                            border.color: row.problem ? root.colors.error : input.activeFocus ? root.colors.primary : root.colors.outlineVariant

                            TextInput {
                                id: input
                                visible: !row.modelData.options
                                anchors.fill: parent
                                anchors.margins: 8
                                clip: true
                                selectByMouse: true
                                color: root.colors.surfaceContent
                                font.family: Appearance.fontFamily
                                font.pixelSize: 13
                                onEditingFinished: row.commit(text)

                                Binding on text {
                                    when: !input.activeFocus
                                    value: row.shown
                                    restoreMode: Binding.RestoreNone
                                }
                            }

                            Label {
                                visible: !!row.modelData.options
                                anchors.centerIn: parent
                                text: `‹  ${row.shown}  ›`
                            }

                            MouseArea {
                                enabled: !!row.modelData.options
                                visible: enabled
                                anchors.fill: parent
                                onClicked: mouse => row.cycle(mouse.x < width / 2 ? -1 : 1)
                            }
                        }

                            // Opens a file manager dialog for file and folder settings.
                            Rectangle {
                                visible: ServiceSettings.pickKind(row.modelData) !== ""
                                implicitWidth: 80
                                implicitHeight: 32
                                radius: Appearance.shape.control
                                color: browseHover.hovered ? root.colors.primary : root.alpha(root.colors.surfaceContainerHighest, Appearance.ui.popup.searchFieldOpacity)

                                HoverHandler {
                                    id: browseHover
                                }

                                Label {
                                    anchors.centerIn: parent
                                    text: "Browse"
                                    color: browseHover.hovered ? root.colors.primaryContent : root.colors.surfaceContent
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: ServiceSettings.browse(row.modelData, row.shown)
                                }
                            }

                        // Reset to default, shown only for settings you changed.
                        Label {
                            Layout.preferredWidth: 24
                            horizontalAlignment: Text.AlignHCenter
                            font.pixelSize: 18
                            text: row.override !== undefined ? "↺" : ""

                            MouseArea {
                                anchors.fill: parent
                                enabled: row.override !== undefined
                                onClicked: {
                                    row.problem = "";
                                    input.focus = false;
                                    ServiceSettings.set(row.modelData, undefined);
                                }
                            }
                        }
                    }
                }
            }
            }
        }
    }
}
