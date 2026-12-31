import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

import "../.."

// Thin popup: parsing, filtering and activation live in ServiceKeybinds.
PanelWindow {
    id: root

    property var colors: ServiceColors
    screen: ServiceScreens.focusedScreen

    readonly property var cfg: Config
    readonly property var kcfg: cfg.keybinds
    readonly property int focusToken: ServiceKeybinds.focusToken
    readonly property int selectedIndex: ServicePopupController.selected("keybinds")

    implicitWidth: kcfg.width
    implicitHeight: kcfg.height

    color: "transparent"
    visible: ServiceKeybinds.visible

    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    function close() {
        ServiceKeybinds.close();
    }

    function columns() {
        return Math.max(1, Math.floor(keybindList.width / keybindList.cellWidth));
    }

    function move(delta) {
        ServicePopupController.move("keybinds", delta, ServiceKeybinds.filteredCount);
        keybindList.positionViewAtIndex(root.selectedIndex, GridView.Contain);
    }

    function moveRows(delta) {
        ServicePopupController.move("keybinds", delta * columns(), ServiceKeybinds.filteredCount);
        keybindList.positionViewAtIndex(root.selectedIndex, GridView.Contain);
    }

    onVisibleChanged: {
        if (visible) {
            searchBox.clear();
            ServicePopupController.setQuery("keybinds", "");
            ServicePopupController.requestFocus("keybinds");
        } else {
            searchBox.clear();
            ServicePopupController.setQuery("keybinds", "");
        }
    }

    onFocusTokenChanged: if (visible && searchBox)
        Qt.callLater(() => searchBox.focusInput())

    FocusScope {
        id: panel

        anchors.fill: parent
        focus: true

        Keys.onEscapePressed: function (event) {
            close();
            event.accepted = true;
        }
        Keys.onDownPressed: root.moveRows(1)
        Keys.onUpPressed: root.moveRows(-1)
        Keys.onRightPressed: root.move(1)
        Keys.onLeftPressed: root.move(-1)
        Keys.onReturnPressed: ServiceKeybinds.activateSelected()
        Keys.onEnterPressed: ServiceKeybinds.activateSelected()
        Keys.onPressed: function (event) {
            if (event.key === Qt.Key_Alt || event.key === Qt.Key_Control) {
                ServiceKeybinds.activateSelected();
                event.accepted = true;
            }
        }

        ComponentPopupContainer {
            anchors.fill: parent

            ComponentPopupHeader {
                icon: "󰌌"
                title: "Keybinds"
                subtitle: ServiceKeybinds.filteredCount + " matches"
            }

            ComponentPopupSearch {
                id: searchBox

                icon: "󰍉"
                placeholder: "Search keybind..."

                onTextEdited: function (text) {
                    ServicePopupController.setQuery("keybinds", text);
                    Qt.callLater(() => keybindList.positionViewAtIndex(0, GridView.Contain));
                }
                onEscapePressed: close()
                onAccepted: ServiceKeybinds.activateSelected()
            }

            ComponentPopupContent {
                GridView {
                    id: keybindList

                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    cellWidth: kcfg.cellWidth
                    cellHeight: kcfg.cellHeight
                    model: ServiceKeybinds.items
                    currentIndex: root.selectedIndex

                    onCurrentIndexChanged: {
                        if (currentIndex >= 0)
                            positionViewAtIndex(currentIndex, GridView.Contain);
                    }

                    delegate: Rectangle {
                        id: itemRoot

                        required property string key
                        required property string description
                        required property int index

                        width: kcfg.cardWidth
                        height: kcfg.cardHeight
                        radius: kcfg.cardRadius
                        color: root.selectedIndex === index ? Qt.rgba(colors.primary.r, colors.primary.g, colors.primary.b, Appearance.stateOpacity.selected) : colors.surfaceContainerHigh
                        border.width: Appearance.border.standard
                        border.color: root.selectedIndex === index ? Qt.rgba(colors.primary.r, colors.primary.g, colors.primary.b, Appearance.stateOpacity.selectedBorder) : Qt.rgba(colors.surfaceContent.r, colors.surfaceContent.g, colors.surfaceContent.b, Appearance.stateOpacity.hover)

                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: Appearance.space.normal
                            spacing: Appearance.space.relaxed - 2

                            Rectangle {
                                Layout.preferredWidth: kcfg.keyBoxWidth
                                Layout.preferredHeight: kcfg.keyBoxHeight
                                radius: kcfg.keyBoxRadius
                                color: Qt.rgba(colors.primary.r, colors.primary.g, colors.primary.b, Appearance.stateOpacity.tile)
                                border.width: Appearance.border.standard
                                border.color: Qt.rgba(colors.primary.r, colors.primary.g, colors.primary.b, Appearance.stateOpacity.scrim)

                                Text {
                                    anchors.fill: parent
                                    anchors.margins: Appearance.space.compact
                                    text: itemRoot.key
                                    color: colors.primary
                                    font.pixelSize: kcfg.keyFontSize
                                    font.bold: true
                                    horizontalAlignment: Text.AlignHCenter
                                    verticalAlignment: Text.AlignVCenter
                                    elide: Text.ElideRight
                                    maximumLineCount: 1
                                    clip: true
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                Layout.maximumWidth: 160
                                spacing: Appearance.space.tiny

                                Text {
                                    Layout.fillWidth: true
                                    text: itemRoot.description
                                    color: colors.surfaceContent
                                    font.pixelSize: kcfg.descFontSize
                                    font.bold: true
                                    opacity: Appearance.stateOpacity.soft
                                    elide: Text.ElideRight
                                    wrapMode: Text.Wrap
                                    maximumLineCount: 2
                                }
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true

                            onEntered: ServicePopupController.setSelected("keybinds", itemRoot.index)
                            onClicked: {
                                ServicePopupController.setSelected("keybinds", itemRoot.index);
                                ServiceKeybinds.activateSelected();
                            }
                            onPressed: function (mouse) {
                                if (mouse.button === Qt.RightButton) {
                                    ServicePopupController.setSelected("keybinds", itemRoot.index);
                                    ServiceKeybinds.activateSelected();
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
