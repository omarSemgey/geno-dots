import QtQuick 6.10
import QtQuick.Layouts 6.10
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland

import "../.."

// Thin popup: state, filters, sorting and log parsing live in ServiceSystemd
// (and workers/systemdWorker.js).
PanelWindow {
    id: root

    property var colors: ServiceColors
    screen: ServiceScreens.focusedScreen

    readonly property var cfg: Config
    readonly property var pcfg: Appearance.ui.popup
    readonly property var scfg: cfg.systemd
    readonly property bool isOpen: ServiceSystemd.visible

    readonly property color okColor: scfg.successColor
    readonly property color warnColor: scfg.warningColor

    implicitWidth: Math.min(screen ? screen.width - 120 : 1400, 1500)
    implicitHeight: Math.min(screen ? screen.height - 120 : 900, 940)

    anchors {
        top: true
        left: true
    }
    margins {
        top: Math.max(40, Math.round(((screen ? screen.height : 1080) - root.implicitHeight) / 2) - 90)
        left: Math.max(40, Math.round(((screen ? screen.width : 1920) - root.implicitWidth) / 2))
    }

    color: "transparent"
    visible: root.isOpen
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    function alpha(c, a) {
        return Qt.rgba(c.r, c.g, c.b, a);
    }

    function levelColor(level) {
        if (level === "error")
            return colors.error;
        if (level === "warning")
            return root.warnColor;
        if (level === "success")
            return root.okColor;
        return colors.surfaceContent;
    }

    function stateColor(active) {
        if (active === "active")
            return root.okColor;
        if (active === "failed")
            return colors.error;
        return root.alpha(colors.surfaceVariantContent, 0.7);
    }

    function shortName(unit) {
        return String(unit ?? "").replace(/\.service$/, "");
    }

    function emptyLogText() {
        if (ServiceSystemd.currentUnit.length === 0)
            return "Select a service";
        if (ServiceSystemd.loadingLogs)
            return "Loading logs…";
        if (ServiceSystemd.logCounts.all === 0)
            return ServiceSystemd.logsError.length > 0 ? ServiceSystemd.logsError : "No journal entries";
        if (ServiceSystemd.visibleLogs.length === 0) {
            const what = ServiceSystemd.logFilter === "error" ? "error" : ServiceSystemd.logFilter === "warning" ? "warning" : "success";
            return "No " + what + " lines in the last " + ServiceSystemd.logCounts.all + " entries";
        }
        return "";
    }

    onVisibleChanged: {
        search.clear();
        if (visible)
            Qt.callLater(() => search.focusInput());
    }

    FocusScope {
        id: panel
        anchors.fill: parent
        focus: true

        Keys.onEscapePressed: function (event) {
            ServiceSystemd.hide();
            event.accepted = true;
        }
        Keys.onDownPressed: {
            ServiceSystemd.move(1);
            list.positionViewAtIndex(ServiceSystemd.selected, ListView.Contain);
        }
        Keys.onUpPressed: {
            ServiceSystemd.move(-1);
            list.positionViewAtIndex(ServiceSystemd.selected, ListView.Contain);
        }
        Keys.onPressed: function (event) {
            const ctrl = (event.modifiers & Qt.ControlModifier) !== 0;
            const shift = (event.modifiers & Qt.ShiftModifier) !== 0;
            if (ctrl && shift && event.key === Qt.Key_C) {
                ServiceSystemd.copyVisible();
                event.accepted = true;
            } else if (ctrl && event.key === Qt.Key_R) {
                ServiceSystemd.refreshUnits();
                event.accepted = true;
            } else if (ctrl && event.key === Qt.Key_F) {
                ServiceSystemd.cycleLogFilter();
                event.accepted = true;
            } else if (ctrl && event.key === Qt.Key_T) {
                ServiceSystemd.toggleTimeMode();
                event.accepted = true;
            } else if (ctrl && event.key === Qt.Key_G) {
                ServiceSystemd.cycleStateFilter();
                event.accepted = true;
            } else if (event.key === Qt.Key_Tab) {
                ServiceSystemd.setScope(ServiceSystemd.scope === "user" ? "system" : "user");
                event.accepted = true;
            }
        }

        ComponentPopupContainer {
            anchors.fill: parent

            ComponentPopupHeader {
                icon: "󰒓"
                title: "Systemd"
                subtitle: (ServiceSystemd.scope === "user" ? "User services" : "System services") + " · newest activity first"
                trailing: (ServiceSystemd.loadingUnits || ServiceSystemd.loadingLogs) ? "Loading…" : ""
            }

            ComponentPopupSearch {
                id: search
                icon: "󰒓"
                placeholder: "Search service or description..."
                onTextEdited: function (text) {
                    ServiceSystemd.setQuery(text);
                    Qt.callLater(() => list.positionViewAtIndex(0, ListView.Beginning));
                }
                onEscapePressed: ServiceSystemd.hide()
                onAccepted: ServiceSystemd.refreshLogs()
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: Appearance.space.normal

                // Left: service list
                Rectangle {
                    Layout.preferredWidth: root.scfg.listWidth
                    Layout.fillHeight: true
                    radius: Appearance.shape.roundedLarge
                    color: root.alpha(colors.surfaceContainerHigh, 0.6)
                    border.width: Appearance.border.standard
                    border.color: root.alpha(colors.surfaceContent, Appearance.stateOpacity.focus)

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: Appearance.space.compact
                        spacing: Appearance.space.compact

                        RowLayout {
                            Layout.fillWidth: true
                            Layout.leftMargin: 2
                            spacing: Appearance.space.tight
                            ComponentPopupChip {
                                colors: root.colors
                                label: "All"
                                count: ServiceSystemd.stateCounts.all
                                active: ServiceSystemd.stateFilter === "all"
                                onClicked: ServiceSystemd.setStateFilter("all")
                            }
                            ComponentPopupChip {
                                colors: root.colors
                                label: "Active"
                                count: ServiceSystemd.stateCounts.active
                                tone: root.okColor
                                dotted: true
                                active: ServiceSystemd.stateFilter === "active"
                                onClicked: ServiceSystemd.setStateFilter("active")
                            }
                            ComponentPopupChip {
                                colors: root.colors
                                label: "Failed"
                                count: ServiceSystemd.stateCounts.failed
                                tone: colors.error
                                dotted: true
                                active: ServiceSystemd.stateFilter === "failed"
                                onClicked: ServiceSystemd.setStateFilter("failed")
                            }
                            Item {
                                Layout.fillWidth: true
                            }
                        }

                        Item {
                            Layout.fillWidth: true
                            Layout.fillHeight: true

                            ListView {
                                id: list
                                anchors.fill: parent
                                clip: true
                                spacing: Appearance.space.tiny
                                boundsBehavior: Flickable.StopAtBounds
                                model: ServiceSystemd.filtered
                                currentIndex: ServiceSystemd.selected

                                delegate: Rectangle {
                                    id: row
                                    required property var modelData
                                    required property int index
                                    width: list.width
                                    height: root.scfg.rowHeight
                                    radius: Appearance.shape.rounded
                                    color: index === ServiceSystemd.selected ? root.alpha(colors.primary, Appearance.stateOpacity.selected) : rowMouse.containsMouse ? root.alpha(colors.surfaceContent, Appearance.stateOpacity.hover) : "transparent"
                                    border.width: index === ServiceSystemd.selected ? 1 : 0
                                    border.color: root.alpha(colors.primary, Appearance.stateOpacity.selectedBorder)

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 12
                                        anchors.rightMargin: 12
                                        spacing: Appearance.space.cozy
                                        Rectangle {
                                            Layout.preferredWidth: 8
                                            Layout.preferredHeight: 8
                                            radius: 4
                                            color: root.stateColor(modelData.active)
                                        }

                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            spacing: 1

                                            Text {
                                                Layout.fillWidth: true
                                                text: root.shortName(modelData.unit)
                                                font.family: Appearance.fontFamily
                                                font.pixelSize: Appearance.typography.bodyMedium.size
                                                font.weight: index === ServiceSystemd.selected ? Font.DemiBold : Font.Medium
                                                color: colors.surfaceContent
                                                elide: Text.ElideRight
                                            }
                                            Text {
                                                Layout.fillWidth: true
                                                visible: text.length > 0
                                                text: String(modelData.description ?? "")
                                                font.family: Appearance.fontFamily
                                                font.pixelSize: Appearance.typography.bodySmall.size
                                                color: root.alpha(colors.surfaceVariantContent, Appearance.stateOpacity.muted)
                                                elide: Text.ElideRight
                                            }
                                        }

                                        ColumnLayout {
                                            Layout.alignment: Qt.AlignVCenter
                                            spacing: 1

                                            Text {
                                                Layout.alignment: Qt.AlignRight
                                                text: String(modelData.sub ?? "")
                                                font.family: Appearance.fontFamily
                                                font.pixelSize: Appearance.typography.bodySmall.size
                                                font.weight: Font.Medium
                                                color: modelData.active === "failed" ? colors.error : root.alpha(colors.surfaceVariantContent, Appearance.stateOpacity.soft)
                                            }
                                            Text {
                                                Layout.alignment: Qt.AlignRight
                                                visible: text.length > 0
                                                text: ServiceSystemd.shortAgo(modelData.last, ServiceSystemd.now)
                                                font.family: Appearance.fontFamily
                                                font.pixelSize: Appearance.typography.caption.size
                                                color: root.alpha(colors.surfaceVariantContent, Appearance.stateOpacity.dim)
                                            }
                                        }
                                    }

                                    MouseArea {
                                        id: rowMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            ServiceSystemd.select(index);
                                            ServiceSystemd.refreshLogs();
                                        }
                                    }
                                }
                            }

                            Text {
                                anchors.centerIn: parent
                                width: parent.width - 24
                                horizontalAlignment: Text.AlignHCenter
                                wrapMode: Text.Wrap
                                visible: ServiceSystemd.loadingUnits || ServiceSystemd.count === 0
                                text: ServiceSystemd.loadingUnits ? "Loading services…" : ServiceSystemd.errorText.length > 0 ? ServiceSystemd.errorText : "No services match"
                                font.family: Appearance.fontFamily
                                font.pixelSize: Appearance.typography.bodySmall.size
                                color: root.alpha(colors.surfaceVariantContent, Appearance.stateOpacity.dim)
                            }
                        }
                    }
                }

                // Right: logs
                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: Appearance.shape.roundedLarge
                    color: root.alpha(colors.surfaceContainerHigh, 0.35)
                    border.width: Appearance.border.standard
                    border.color: root.alpha(colors.surfaceContent, Appearance.stateOpacity.focus)

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: Appearance.space.normal
                        spacing: Appearance.space.compact

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Appearance.space.cozy
                            Text {
                                Layout.fillWidth: true
                                text: ServiceSystemd.currentUnit.length > 0 ? ServiceSystemd.currentUnit : "Select a service"
                                font.family: Appearance.fontFamily
                                font.pixelSize: Appearance.typography.section.size
                                font.weight: Font.DemiBold
                                color: colors.surfaceContent
                                elide: Text.ElideRight
                            }

                            Rectangle {
                                visible: ServiceSystemd.current !== null
                                implicitWidth: statusText.implicitWidth + 20
                                implicitHeight: 24
                                radius: 12
                                color: root.alpha(root.stateColor(ServiceSystemd.current ? ServiceSystemd.current.active : ""), Appearance.stateOpacity.selected)

                                Text {
                                    id: statusText
                                    anchors.centerIn: parent
                                    text: ServiceSystemd.current ? (ServiceSystemd.current.active + " · " + ServiceSystemd.current.sub) : ""
                                    font.family: Appearance.fontFamily
                                    font.pixelSize: Appearance.typography.bodySmall.size
                                    font.weight: Font.Medium
                                    color: root.stateColor(ServiceSystemd.current ? ServiceSystemd.current.active : "")
                                }
                            }
                        }

                        Text {
                            visible: ServiceSystemd.current !== null
                            Layout.fillWidth: true
                            text: ServiceSystemd.current ? String(ServiceSystemd.current.description ?? "") : ""
                            font.family: Appearance.fontFamily
                            font.pixelSize: Appearance.typography.bodySmall.size
                            color: root.alpha(colors.surfaceVariantContent, Appearance.stateOpacity.dim)
                            elide: Text.ElideRight
                        }

                        // Level filter on the left, time style and copy on the right.
                        RowLayout {
                            Layout.fillWidth: true
                            Layout.topMargin: 2
                            spacing: Appearance.space.tight
                            ComponentPopupChip {
                                colors: root.colors
                                label: "All"
                                count: ServiceSystemd.logCounts.all
                                active: ServiceSystemd.logFilter === "all"
                                onClicked: ServiceSystemd.setLogFilter("all")
                            }
                            ComponentPopupChip {
                                colors: root.colors
                                label: "Errors"
                                count: ServiceSystemd.logCounts.error
                                tone: colors.error
                                dotted: true
                                active: ServiceSystemd.logFilter === "error"
                                onClicked: ServiceSystemd.setLogFilter("error")
                            }
                            ComponentPopupChip {
                                colors: root.colors
                                label: "Warnings"
                                count: ServiceSystemd.logCounts.warning
                                tone: root.warnColor
                                dotted: true
                                active: ServiceSystemd.logFilter === "warning"
                                onClicked: ServiceSystemd.setLogFilter("warning")
                            }
                            ComponentPopupChip {
                                colors: root.colors
                                label: "Success"
                                count: ServiceSystemd.logCounts.success
                                tone: root.okColor
                                dotted: true
                                active: ServiceSystemd.logFilter === "success"
                                onClicked: ServiceSystemd.setLogFilter("success")
                            }

                            Item {
                                Layout.fillWidth: true
                            }

                            ComponentPopupChip {
                                colors: root.colors
                                label: "Ago"
                                active: ServiceSystemd.timeMode === "relative"
                                onClicked: ServiceSystemd.setTimeMode("relative")
                            }
                            ComponentPopupChip {
                                colors: root.colors
                                label: "Clock"
                                active: ServiceSystemd.timeMode === "clock"
                                onClicked: ServiceSystemd.setTimeMode("clock")
                            }
                            ComponentPopupChip {
                                colors: root.colors
                                label: ServiceSystemd.copied ? "Copied" : "Copy"
                                active: ServiceSystemd.copied
                                tone: root.okColor
                                onClicked: ServiceSystemd.copyVisible()
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: 1
                            color: root.alpha(colors.surfaceContent, 0.08)
                        }

                        Item {
                            Layout.fillWidth: true
                            Layout.fillHeight: true

                            ListView {
                                id: logList
                                anchors.fill: parent
                                clip: true
                                spacing: Appearance.space.micro
                                cacheBuffer: 600
                                boundsBehavior: Flickable.StopAtBounds
                                model: ServiceSystemd.visibleLogs
                                ScrollBar.vertical: ScrollBar {
                                    policy: ScrollBar.AsNeeded
                                }

                                // Newest lines are at the bottom; land there whenever the content changes.
                                // Delegates have different heights, so settle in two passes.
                                property int settlePass: 0
                                Timer {
                                    id: toEnd
                                    interval: 60
                                    onTriggered: {
                                        logList.positionViewAtEnd();
                                        if (logList.settlePass < 1) {
                                            logList.settlePass++;
                                            toEnd.restart();
                                        }
                                    }
                                }
                                Connections {
                                    target: ServiceSystemd
                                    function onVisibleLogsChanged() {
                                        logList.settlePass = 0;
                                        toEnd.restart();
                                    }
                                }

                                delegate: Item {
                                    id: entry
                                    required property var modelData
                                    required property int index

                                    readonly property bool isDay: modelData.kind === "day"
                                    readonly property var prev: index > 0 ? logList.model[index - 1] : null
                                    readonly property string timeText: isDay ? "" : ServiceSystemd.timeLabel(modelData.t, ServiceSystemd.timeMode, ServiceSystemd.now)
                                    readonly property string prevTimeText: (prev && prev.kind === "line") ? ServiceSystemd.timeLabel(prev.t, ServiceSystemd.timeMode, ServiceSystemd.now) : ""
                                    readonly property color tone: root.levelColor(isDay ? "info" : modelData.level)
                                    readonly property bool loud: !isDay && (modelData.level === "error" || modelData.level === "warning" || modelData.level === "success")

                                    width: logList.width - 12
                                    height: isDay ? 34 : Math.max(26, messageText.implicitHeight + 10)

                                    // Day separator (clock mode)
                                    RowLayout {
                                        visible: entry.isDay
                                        anchors.fill: parent
                                        spacing: Appearance.space.cozy
                                        Rectangle {
                                            Layout.fillWidth: true
                                            implicitHeight: 1
                                            color: root.alpha(colors.surfaceContent, 0.08)
                                        }
                                        Text {
                                            text: entry.isDay ? ServiceSystemd.dayLabel(modelData.t, ServiceSystemd.now) : ""
                                            font.family: Appearance.fontFamily
                                            font.pixelSize: Appearance.typography.bodySmall.size
                                            font.weight: Font.Medium
                                            color: root.alpha(colors.surfaceVariantContent, Appearance.stateOpacity.soft)
                                        }
                                        Rectangle {
                                            Layout.fillWidth: true
                                            implicitHeight: 1
                                            color: root.alpha(colors.surfaceContent, 0.08)
                                        }
                                    }

                                    // Log line
                                    Rectangle {
                                        visible: !entry.isDay
                                        anchors.fill: parent
                                        radius: Appearance.shape.soft
                                        color: lineMouse.containsMouse ? root.alpha(colors.surfaceContent, Appearance.stateOpacity.hover) : (!entry.isDay && modelData.level === "error") ? root.alpha(colors.error, 0.09) : (!entry.isDay && modelData.level === "warning") ? root.alpha(root.warnColor, 0.07) : "transparent"

                                        Rectangle {
                                            anchors.left: parent.left
                                            anchors.leftMargin: 3
                                            anchors.verticalCenter: parent.verticalCenter
                                            width: 3
                                            height: parent.height - 10
                                            radius: 1.5
                                            color: entry.loud ? entry.tone : "transparent"
                                        }

                                        Text {
                                            id: timeLabelText
                                            anchors.left: parent.left
                                            anchors.leftMargin: 16
                                            anchors.top: parent.top
                                            anchors.topMargin: 5
                                            width: 96
                                            text: entry.timeText
                                            visible: !entry.isDay && entry.timeText.length > 0
                                            font.family: "monospace"
                                            font.pixelSize: Appearance.font.medium
                                            color: root.alpha(colors.surfaceVariantContent, Appearance.stateOpacity.soft)
                                            elide: Text.ElideRight
                                        }

                                        Text {
                                            id: messageText
                                            anchors.left: parent.left
                                            anchors.leftMargin: 120
                                            anchors.right: parent.right
                                            anchors.rightMargin: (!entry.isDay && modelData.n > 1) ? 56 : 10
                                            anchors.top: parent.top
                                            anchors.topMargin: 5
                                            text: entry.isDay ? "" : modelData.msg
                                            wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                                            font.family: "monospace"
                                            font.pixelSize: Appearance.font.medium
                                            color: !entry.isDay && modelData.level === "info" ? root.alpha(colors.surfaceContent, 0.85) : entry.tone
                                        }

                                        Rectangle {
                                            visible: !entry.isDay && modelData.n > 1
                                            anchors.right: parent.right
                                            anchors.rightMargin: 10
                                            anchors.top: parent.top
                                            anchors.topMargin: 4
                                            implicitWidth: repeatText.implicitWidth + 14
                                            implicitHeight: 18
                                            radius: 9
                                            color: root.alpha(entry.tone, 0.18)

                                            Text {
                                                id: repeatText
                                                anchors.centerIn: parent
                                                text: "×" + (entry.isDay ? 0 : modelData.n)
                                                font.family: Appearance.fontFamily
                                                font.pixelSize: Appearance.typography.caption.size
                                                font.weight: Font.DemiBold
                                                color: entry.tone
                                            }
                                        }

                                        MouseArea {
                                            id: lineMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: ServiceSystemd.copyLine(modelData.msg)
                                        }
                                    }
                                }
                            }

                            Text {
                                anchors.centerIn: parent
                                width: parent.width - 24
                                horizontalAlignment: Text.AlignHCenter
                                wrapMode: Text.Wrap
                                visible: text.length > 0
                                text: root.emptyLogText()
                                font.family: Appearance.fontFamily
                                font.pixelSize: Appearance.typography.bodySmall.size
                                color: root.alpha(colors.surfaceVariantContent, Appearance.stateOpacity.dim)
                            }
                        }

                        Text {
                            Layout.fillWidth: true
                            text: "Ctrl+F level  ·  Ctrl+T time  ·  Ctrl+G state  ·  Tab user/system  ·  Ctrl+R refresh  ·  click a line to copy it  ·  Ctrl+Shift+C copy all shown"
                            font.family: Appearance.fontFamily
                            font.pixelSize: Appearance.typography.caption.size
                            color: root.alpha(colors.surfaceVariantContent, Appearance.stateOpacity.dim)
                            elide: Text.ElideRight
                        }
                    }
                }
            }
        }
    }
}
