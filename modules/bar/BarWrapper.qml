import Quickshell
import Quickshell.Wayland
import QtQuick 6.10
import "../.."

Scope {
    readonly property var config: Config

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: window
            visible: ServiceBar.visible

            property var modelData

            screen: modelData
            anchors {
                top: true
                left: true
                right: true
            }

            exclusiveZone: config.bar.height

            // Constant height: resizing a layer-shell window makes the compositor
            // reposition it, which shows up as the bar jumping. The input region
            // below is updated instead.
            implicitHeight: config.bar.height + Math.max(Appearance.ui.panel.networkImplicitHeight, Appearance.ui.panel.bluetoothImplicitHeight) + config.bar.popup.hostPadding
            color: "transparent"

            mask: Region {
                item: barLoader.item?.inputMaskItem ?? null
            }

            WlrLayershell.keyboardFocus: ServiceBar.keyboardFocus ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

            Loader {
                id: barLoader
                anchors.fill: parent
                source: "Bar.qml"

                onStatusChanged: {
                    if (status === Loader.Ready) {
                        item.screen = Qt.binding(() => modelData);
                        item.barWindow = Qt.binding(() => window);
                    }
                }
            }
        }
    }
}
