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

    implicitWidth: Appearance.ui.window.omniboxWidth
    implicitHeight: Appearance.ui.window.keybindsHeight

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
                    spacing: Appearance.space.compact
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
                        height: Appearance.ui.popup.itemHeight
                        radius: ecfg.cardRadius

                        property bool hovered: false

                        color: root.selectedIndex === index ? Qt.rgba(colors.primary.r, colors.primary.g, colors.primary.b, Appearance.stateOpacity.selected) : colors.surfaceContainerHigh
                        border.width: Appearance.border.standard
                        border.color: root.selectedIndex === index ? Qt.rgba(colors.primary.r, colors.primary.g, colors.primary.b, Appearance.stateOpacity.selectedBorder) : Qt.rgba(colors.surfaceContent.r, colors.surfaceContent.g, colors.surfaceContent.b, Appearance.stateOpacity.hover)

                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: ecfg.itemMargin
                            spacing: Appearance.space.normal

                            Rectangle {
                                Layout.preferredWidth: ecfg.iconTileSize
                                Layout.preferredHeight: ecfg.iconTileSize
                                radius: ecfg.iconTileRadius
                                color: Qt.rgba(colors.primary.r, colors.primary.g, colors.primary.b, Appearance.stateOpacity.tile)

                                Text {
                                    anchors.centerIn: parent
                                    text: itemRoot.emoji
                                    font.pixelSize: Appearance.typography.glyphLarge.size
                                    color: colors.surfaceContent
                                }
                            }

                            Text {
                                Layout.fillWidth: true
                                text: itemRoot.keywords
                                color: colors.surfaceContent
                                font.family: Appearance.fontFamily
                                font.pixelSize: Appearance.ui.popup.itemTitleSize - 1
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
                font.family: Appearance.font.family
                font.pixelSize: root.ecfg.emptyMessageSize
                color: colors.surfaceVariantContent
            }
        }
    }
}
