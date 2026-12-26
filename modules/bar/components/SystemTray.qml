import QtQuick 6.10
import QtQuick.Layouts 6.10
import Quickshell
import "../../.."

RowLayout {
    id: root
    spacing: Config.bar.islands.pillInnerSpacing

    readonly property var tray: ServiceSystemTray
    property bool hasItems: tray.hasItems
    property var barWindow
    property var colors

    Repeater {
        model: root.tray.items

        delegate: Rectangle {
            readonly property bool hiddenTrayItem: {
                const name = String(modelData?.id ?? "")
                    + " " + String(modelData?.title ?? "")
                    + " " + String(modelData?.tooltipTitle ?? "")
                    + " " + String(modelData?.tooltip ?? "");
                return name.toLowerCase().includes("zapfast");
            }

            visible: !hiddenTrayItem
            Layout.preferredWidth: hiddenTrayItem ? 0 : Config.bar.indicators.trayBoxSize
            Layout.preferredHeight: hiddenTrayItem ? 0 : Config.bar.indicators.trayBoxSize
            radius: Config.radius.xs
            color: "transparent"

            Image {
                anchors.centerIn: parent
                width: Config.bar.indicators.trayIconSize
                height: Config.bar.indicators.trayIconSize
                source: root.tray.iconUrl(modelData.icon)
                visible: status === Image.Ready
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor

                acceptedButtons: Qt.LeftButton | Qt.RightButton

                onClicked: mouse => {
                    if (mouse.button === Qt.LeftButton)
                        root.tray.activate(modelData);
                    else if (mouse.button === Qt.RightButton) {
                        const pos = mapToItem(null, width / 2, height);
                        root.tray.showMenu(modelData, root.barWindow, pos.x, pos.y);
                    }
                }
            }
        }
    }
}
