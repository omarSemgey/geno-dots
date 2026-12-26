import Quickshell
import QtQuick 6.10
import "../../.."

Item {
    id: root

    property var screen
    property var colors: ServiceColors

    readonly property var cfg: Config
    readonly property var wcfg: cfg.bar.workspaces
    readonly property var hypr: ServiceHypr
    readonly property int activeWsId: hypr.activeWorkspaceId(root.screen)
    readonly property var workspaces: hypr.visibleWorkspaces(root.screen)

    implicitWidth: layout.implicitWidth
    implicitHeight: layout.implicitHeight

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.NoButton
        hoverEnabled: true

        onWheel: wheel => {
            const direction = wheel.angleDelta.y < 0 ? -1 : 1;
            root.hypr.cycleWorkspace(root.screen, direction);
        }
    }

    Row {
        id: layout
        anchors.centerIn: parent
        spacing: root.wcfg.spacing

        Repeater {
            model: root.workspaces

            delegate: ModuleWorkspace {
                required property var modelData
                colors: root.colors

                workspaceId: modelData.id
                isActive: root.activeWsId === modelData.id
                isOccupied: root.hypr.isOccupied(modelData)
                apps: root.hypr.windowClasses(modelData)
                onClicked: root.hypr.activateWorkspace(modelData.id)
            }
        }
    }
}
