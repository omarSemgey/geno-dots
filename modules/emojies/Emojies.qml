import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

import "../.."

// Thin popup: DB loading, recents, filtering and copying are service-owned.
PanelWindow {
    id: root

    property var colors: ServiceColors
    screen: ServiceScreens.focusedScreen

    readonly property var cfg: Config
    readonly property var ecfg: cfg.emojies
    readonly property int focusToken: ServiceEmojies.focusToken
    readonly property int selectedIndex: ServicePopupController.selected("emojies")
    readonly property bool noResults: ServiceEmojies.noResults

    implicitWidth: cfg.ui.window.omniboxWidth
    implicitHeight: cfg.ui.window.keybindsHeight

    // No anchors, same as Keybinds: the compositor centers the window in the free area under
    // the bar, so every popup of this height has exactly the same top edge.

    color: "transparent"
    visible: ServiceEmojies.visible

    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    function close() {
        ServiceEmojies.close();
    }

    onVisibleChanged: {
        if (visible) {
            searchBox.clear();
            ServicePopupController.requestFocus("emojies");
        } else {
            searchBox.clear();
        }
    }

    onFocusTokenChanged: if (visible && searchBox)
        Qt.callLater(() => searchBox.focusInput())

    Connections {
        target: ServiceEmojies
        function onFilteredCountChanged() {
            if (emojiesList && ServiceEmojies.filteredCount > 0)
                emojiesList.positionViewAtIndex(0, ListView.Contain);
        }
    }

    FocusScope {
        id: panel

        anchors.fill: parent
        focus: true

        Keys.onEscapePressed: function (event) {
            close();
            event.accepted = true;
        }
        Keys.onDownPressed: {
            ServicePopupController.move("emojies", 1, ServiceEmojies.filteredCount);
            emojiesList.positionViewAtIndex(root.selectedIndex, ListView.Contain);
        }
        Keys.onUpPressed: {
            ServicePopupController.move("emojies", -1, ServiceEmojies.filteredCount);
            emojiesList.positionViewAtIndex(root.selectedIndex, ListView.Contain);
        }
        Keys.onReturnPressed: ServiceEmojies.copySelected()
        Keys.onEnterPressed: ServiceEmojies.copySelected()

        ComponentPopupContainer {
            anchors.fill: parent

            ComponentPopupHeader {
                icon: "󰞅"
                title: "Emoji"
                subtitle: ServiceEmojies.filteredCount + " matches"
            }

            ComponentPopupSearch {
                id: searchBox

                icon: "󰍉"
                placeholder: "Search emoji..."

                onTextEdited: function (text) {
                    ServicePopupController.setQuery("emojies", text);
                }
                onEscapePressed: close()
                onAccepted: ServiceEmojies.copySelected()
            }

            ComponentPopupContent {
                ListView {
                    id: emojiesList

                    Layout.fillWidth: true
                    Layout.fillHeight: !root.noResults
                    visible: !root.noResults
                    clip: true
                    spacing: cfg.spacing.small
                    model: ServiceEmojies.items
                    currentIndex: root.selectedIndex

                    onCurrentIndexChanged: {
                        if (currentIndex >= 0)
                            positionViewAtIndex(currentIndex, ListView.Contain);
                    }

                    delegate: Rectangle {
                        id: itemRoot

                        required property string emoji
                        required property string keywords
                        required property int index

                        width: emojiesList.width
                        height: cfg.ui.popup.itemHeight
                        radius: ecfg.cardRadius

                        property bool hovered: false

                        color: root.selectedIndex === index ? Qt.rgba(colors.primary.r, colors.primary.g, colors.primary.b, cfg.stateOpacity.selected) : colors.surfaceContainerHigh
                        border.width: 1
                        border.color: root.selectedIndex === index ? Qt.rgba(colors.primary.r, colors.primary.g, colors.primary.b, cfg.stateOpacity.selectedBorder) : Qt.rgba(colors.surfaceContent.r, colors.surfaceContent.g, colors.surfaceContent.b, cfg.stateOpacity.hover)

                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: ecfg.itemMargin
                            spacing: cfg.spacing.medium

                            Rectangle {
                                Layout.preferredWidth: ecfg.iconTileSize
                                Layout.preferredHeight: ecfg.iconTileSize
                                radius: ecfg.iconTileRadius
                                color: Qt.rgba(colors.primary.r, colors.primary.g, colors.primary.b, cfg.stateOpacity.tile)

                                Text {
                                    anchors.centerIn: parent
                                    text: itemRoot.emoji
                                    font.pixelSize: cfg.typography.glyphLarge.size
                                    color: colors.surfaceContent
                                }
                            }

                            Text {
                                Layout.fillWidth: true
                                text: itemRoot.keywords
                                color: colors.surfaceContent
                                font.family: cfg.fontFamily
                                font.pixelSize: cfg.ui.popup.itemTitleSize - 1
                                elide: Text.ElideRight
                                verticalAlignment: Text.AlignVCenter
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true

                            onEntered: {
                                itemRoot.hovered = true;
                                ServicePopupController.setSelected("emojies", itemRoot.index);
                            }
                            onExited: itemRoot.hovered = false
                            onClicked: {
                                ServicePopupController.setSelected("emojies", itemRoot.index);
                                ServiceEmojies.copySelected();
                            }
                        }
                    }
                }
            }

            Text {
                Layout.fillWidth: true
                Layout.fillHeight: true

                visible: root.noResults
                text: "No emojis matched."
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                font.family: root.cfg.font.family
                font.pixelSize: root.ecfg.emptyMessageSize
                color: colors.surfaceVariantContent
            }
        }
    }
}
