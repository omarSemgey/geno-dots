import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

import "../.."

// Thin popup: all data, MIME detection and thumbnail decoding live in
// ServiceClipboard and are loaded at shell startup.
PanelWindow {
    id: root

    property var colors: ServiceColors
    screen: ServiceScreens.focusedScreen

    readonly property var cfg: Config
    readonly property var pcfg: Appearance.ui.popup
    readonly property var mcfg: cfg.clipboard
    readonly property var clipboardService: ServiceClipboard
    readonly property int focusToken: ServiceClipboard.focusToken

    readonly property var items: ServiceClipboard.filteredItems
    readonly property int selectedIndex: ServicePopupController.selected("clipboard")
    readonly property bool noResults: ServiceClipboard.noResults
    readonly property bool deleteMode: ServiceClipboard.deleteMode

    implicitWidth: Appearance.ui.window.omniboxWidth
    implicitHeight: Appearance.ui.window.keybindsHeight

    // No anchors, same as Keybinds: the compositor centers the window in the free area under
    // the bar, so every popup of this height has exactly the same top edge.

    color: "transparent"
    visible: ServiceClipboard.visible

    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    function alpha(c, a) {
        return Qt.rgba(c.r, c.g, c.b, a);
    }

    function currentItem() {
        return ServiceClipboard.filteredItems[ServicePopupController.selected("clipboard")];
    }

    function activate(item) {
        ServiceClipboard.activate(item);
    }

    function select(index) {
        ServicePopupController.setSelected("clipboard", index);
    }

    function close() {
        ServiceClipboard.close();
    }

    onVisibleChanged: {
        if (visible) {
            Qt.callLater(() => {
                searchBox.clear();
                ServicePopupController.requestFocus("clipboard");
            });
        } else {
            searchBox.clear();
            ServicePopupController.setQuery("clipboard", "");
        }
    }

    onFocusTokenChanged: if (visible && searchBox)
        Qt.callLater(() => searchBox.focusInput())

    onItemsChanged: if (clipboardList)
        Qt.callLater(() => clipboardList.positionViewAtIndex(0, ListView.Contain))

    FocusScope {
        id: panel

        anchors.fill: parent
        focus: true

        Keys.onEscapePressed: function (event) {
            ServiceClipboard.setDeleteMode(false);
            root.close();
            event.accepted = true;
        }
        Keys.onDownPressed: {
            ServicePopupController.move("clipboard", 1, root.items.length);
            if (clipboardList)
                clipboardList.positionViewAtIndex(root.selectedIndex, ListView.Contain);
        }
        Keys.onUpPressed: {
            ServicePopupController.move("clipboard", -1, root.items.length);
            if (clipboardList)
                clipboardList.positionViewAtIndex(root.selectedIndex, ListView.Contain);
        }
        Keys.onReturnPressed: root.activate(root.currentItem())
        Keys.onEnterPressed: root.activate(root.currentItem())

        ComponentPopupContainer {
            anchors.fill: parent

            ComponentPopupHeader {
                icon: "󰅌"
                title: "Clipboard"
                subtitle: root.items.length + " items"
            }

            ComponentPopupSearch {
                id: searchBox

                icon: "󰍉"
                placeholder: "Search clipboard..."

                onTextEdited: function (text) {
                    ServicePopupController.setQuery("clipboard", text);
                    Qt.callLater(() => clipboardList.positionViewAtIndex(0, ListView.Contain));
                }
                onEscapePressed: {
                    ServiceClipboard.setDeleteMode(false);
                    root.close();
                }
                onAccepted: root.activate(root.currentItem())
            }

            Rectangle {
                id: deleteButton

                Layout.fillWidth: true
                Layout.preferredHeight: pcfg.buttonHeight
                radius: pcfg.buttonRadius
                color: root.deleteMode ? root.alpha(colors.error, Appearance.stateOpacity.border) : deleteArea.containsMouse ? root.alpha(colors.error, Appearance.stateOpacity.selected) : colors.surfaceContainerHigh
                border.width: Appearance.border.standard
                border.color: root.alpha(colors.error, Appearance.stateOpacity.selectedBorder)

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: mcfg.deleteAreaMargin
                    spacing: Appearance.space.normal

                    Text {
                        text: root.deleteMode ? "󰜺" : "󰆴"
                        font.family: Appearance.materialIconFont
                        font.pixelSize: Appearance.typography.heading.size
                        color: colors.error
                    }

                    Text {
                        Layout.fillWidth: true
                        text: root.deleteMode ? "Delete mode active" : "Delete clipboard items"
                        color: colors.error
                        font.family: Appearance.fontFamily
                        font.pixelSize: pcfg.buttonLabelSize
                    }
                }

                MouseArea {
                    id: deleteArea
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: ServiceClipboard.setDeleteMode(!root.deleteMode)
                }
            }

            ComponentPopupContent {
                ListView {
                    id: clipboardList

                    Layout.fillWidth: true
                    Layout.fillHeight: !root.noResults
                    visible: !root.noResults
                    clip: true
                    spacing: Appearance.space.compact
                    model: root.items

                    delegate: Rectangle {
                        id: itemRoot

                        required property var modelData
                        required property int index
                        readonly property bool selected: root.selectedIndex === index
                        readonly property bool isImage: modelData.mime.startsWith("image/")

                        width: clipboardList.width
                        height: isImage ? mcfg.imageHeight : mcfg.itemHeight
                        radius: mcfg.cardRadius
                        color: selected ? root.alpha(colors.primary, Appearance.stateOpacity.selected) : colors.surfaceContainerHigh
                        border.width: Appearance.border.standard
                        border.color: selected ? root.alpha(colors.primary, Appearance.stateOpacity.selectedBorder) : root.alpha(colors.surfaceContent, Appearance.stateOpacity.hover)

                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: mcfg.iconMargin
                            spacing: Appearance.space.normal

                            Rectangle {
                                Layout.preferredWidth: mcfg.iconTileSize
                                Layout.preferredHeight: mcfg.iconTileSize
                                radius: mcfg.iconTileRadius
                                color: root.alpha(colors.primary, Appearance.stateOpacity.tile)

                                Text {
                                    anchors.centerIn: parent
                                    text: ServiceClipboard.itemIcon(itemRoot.modelData.mime)
                                    font.family: Appearance.materialIconFont
                                    font.pixelSize: Appearance.typography.heading.size
                                    color: colors.primary
                                }
                            }

                            Loader {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                sourceComponent: itemRoot.isImage ? imagePreview : textPreview

                                Component {
                                    id: imagePreview

                                    Image {
                                        readonly property string path: ServiceClipboard.thumbnailSource(itemRoot.modelData)

                                        anchors.fill: parent
                                        source: path
                                        fillMode: Image.PreserveAspectFit
                                        asynchronous: true
                                        cache: false

                                        Component.onCompleted: ServiceClipboard.requestThumbnail(itemRoot.modelData)
                                    }
                                }

                                Component {
                                    id: textPreview

                                    Text {
                                        anchors.fill: parent
                                        text: itemRoot.modelData.label
                                        color: colors.surfaceContent
                                        font.family: Appearance.fontFamily
                                        font.pixelSize: pcfg.itemTitleSize - 1
                                        elide: Text.ElideRight
                                        maximumLineCount: 1
                                        verticalAlignment: Text.AlignVCenter
                                    }
                                }
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            onEntered: root.select(itemRoot.index)
                            onClicked: {
                                root.select(itemRoot.index);
                                root.activate(itemRoot.modelData);
                            }
                        }
                    }
                }
            }

            Text {
                Layout.fillWidth: true
                Layout.fillHeight: true

                visible: root.noResults
                text: "No clipboard matches."
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                font.family: Appearance.font.family
                font.pixelSize: root.mcfg.emptyMessageSize
                color: colors.surfaceVariantContent
            }
        }
    }
}
