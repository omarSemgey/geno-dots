import QtQuick 6.10
import QtQuick.Layouts 6.10
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

import "../.."

// Month view opened from the bar clock. The view owns only navigation state;
// all date math lives in ServiceTime. Cell size is derived from the window
// width so the 7 columns always fit inside the card.
PanelWindow {
    id: root

    property var colors: ServiceColors
    screen: ServiceScreens.focusedScreen

    readonly property var cfg: Config
    readonly property var ccfg: cfg.calendar
    readonly property var pcfg: cfg.ui.popup
    readonly property int anchorGap: ccfg.anchorGap
    readonly property int columns: ccfg.columns
    readonly property int rows: ccfg.rows
    readonly property int cellCount: root.columns * root.rows
    readonly property int navButtonSize: ccfg.navIconSize + cfg.spacing.large
    readonly property int navHighlightSize: root.navButtonSize - cfg.spacing.tiny
    readonly property bool isOpen: ServiceShellState.isOpen("calendar")

    property int viewYear: ServiceTime.today().getFullYear()
    property int viewMonth: ServiceTime.today().getMonth()

    // Rebuilt only when the viewed month or the calendar day changes, so the
    // per-second clock tick never touches the grid.
    property var cells: []
    property int firstOffset: 0
    readonly property string todayStamp: Qt.formatDate(ServiceTime.today(), "yyyy-MM-dd")
    readonly property bool onCurrentMonth: {
        const t = ServiceTime.today();
        return root.viewYear === t.getFullYear() && root.viewMonth === t.getMonth();
    }
    readonly property bool viewingPast: root.viewYear * 12 + root.viewMonth < ServiceTime.today().getFullYear() * 12 + ServiceTime.today().getMonth()
    readonly property int todayColumn: (ServiceTime.today().getDay() + root.columns - 1) % root.columns

    readonly property int gap: ccfg.gridSpacing
    readonly property int cellSize: Math.min(ccfg.cellSize, Math.floor((ccfg.width - pcfg.contentMargin * 2 - gap * (root.columns - 1)) / root.columns))

    implicitWidth: cellSize * root.columns + gap * (root.columns - 1) + pcfg.contentMargin * 2
    implicitHeight: body.implicitHeight + pcfg.contentMargin * 2

    anchors {
        top: true
        left: true
    }

    margins {
        top: cfg.bar.layout.containerMarginTop + cfg.bar.islands.centerHeight + root.anchorGap
        left: Math.max(0, Math.round((screen.width - root.implicitWidth) / 2))
    }

    color: "transparent"
    visible: root.isOpen

    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    function alpha(c, a) {
        return Qt.rgba(c.r, c.g, c.b, a);
    }

    function close() {
        ServiceShellState.close("calendar");
    }

    function rebuild() {
        root.cells = ServiceTime.monthCells(root.viewYear, root.viewMonth);
        const first = root.cells.findIndex(c => c.day > 0);
        root.firstOffset = first < 0 ? 0 : first;
    }

    function shift(delta) {
        const next = ServiceTime.shiftMonth(root.viewYear, root.viewMonth, delta);
        root.viewYear = next.year;
        root.viewMonth = next.month;
        monthSwap.restart();
    }

    function goToday() {
        const now = ServiceTime.today();
        root.viewYear = now.getFullYear();
        root.viewMonth = now.getMonth();
        monthSwap.restart();
    }

    onViewYearChanged: root.rebuild()
    onViewMonthChanged: root.rebuild()
    onTodayStampChanged: root.rebuild()
    Component.onCompleted: root.rebuild()

    onVisibleChanged: if (visible) {
        root.goToday();
        panel.open();
    }

    FocusScope {
        id: panel

        anchors.fill: parent
        focus: true

        function open() {
            reveal.height = root.ccfg.openCollapsedHeight;
            revealScale.xScale = root.ccfg.openScaleX;
            openFromClock.restart();
        }

        ParallelAnimation {
            id: openFromClock

            NumberAnimation {
                target: reveal
                property: "height"
                from: root.ccfg.openCollapsedHeight
                to: root.implicitHeight
                duration: ComponentMaterial3Anim.feature.barPopupOpen
                easing.type: ComponentMaterial3Anim.easing.standard
            }
            NumberAnimation {
                target: revealScale
                property: "xScale"
                from: root.ccfg.openScaleX
                to: ComponentMaterial3Anim.sc("full")
                duration: ComponentMaterial3Anim.feature.barPopupOpen
                easing.type: ComponentMaterial3Anim.easing.spring
            }
        }

        Keys.onEscapePressed: function (event) {
            root.close();
            event.accepted = true;
        }
        Keys.onLeftPressed: root.shift(-1)
        Keys.onRightPressed: root.shift(1)

        Item {
            id: reveal

            x: 0
            y: 0
            width: panel.width
            height: panel.height
            clip: true

            transform: Scale {
                id: revealScale

                origin.x: reveal.width / 2
                origin.y: 0
                xScale: ComponentMaterial3Anim.sc("full")
                yScale: ComponentMaterial3Anim.sc("full")
            }

            ComponentPopupContainer {
                anchors.fill: parent

                ColumnLayout {
                    id: body

                    Layout.fillWidth: true
                    spacing: cfg.spacing.medium

                    ComponentPopupHeader {
                        icon: "󰃭"
                        title: "Calendar"
                        subtitle: Qt.formatDate(ServiceTime.today(), "dddd, MMMM d")
                    }

                    // ---- header: month + year on the left, prev/next pill on the right
                    Item {
                        Layout.fillWidth: true
                        Layout.preferredHeight: ccfg.headerHeight

                        RowLayout {
                            anchors {
                                left: parent.left
                                verticalCenter: parent.verticalCenter
                            }
                            spacing: cfg.spacing.small

                            Text {
                                text: Qt.formatDateTime(new Date(root.viewYear, root.viewMonth, 1), "MMMM")
                                font.family: cfg.fontFamily
                                font.pixelSize: ccfg.headerSize + cfg.spacing.small
                                font.weight: Font.DemiBold
                                color: colors.surfaceContent
                            }

                            Text {
                                Layout.alignment: Qt.AlignBottom
                                Layout.bottomMargin: cfg.spacing.tiny / 2
                                text: String(root.viewYear)
                                font.family: cfg.fontFamily
                                font.pixelSize: ccfg.headerSize
                                font.weight: Font.Medium
                                color: root.alpha(colors.surfaceVariantContent, cfg.stateOpacity.muted)
                            }
                        }

                        Rectangle {
                            anchors {
                                right: parent.right
                                verticalCenter: parent.verticalCenter
                            }
                            width: root.navButtonSize * 2 + cfg.spacing.small
                            height: root.navButtonSize + cfg.spacing.tiny / 2
                            radius: height / 2
                            color: colors.surfaceContainerHigh
                            border.width: pcfg.borderWidth
                            border.color: root.alpha(colors.outlineVariant, cfg.stateOpacity.medium)

                            Row {
                                anchors.centerIn: parent

                                Repeater {
                                    model: [
                                        {
                                            glyph: "󰅁",
                                            delta: -1
                                        },
                                        {
                                            glyph: "󰅂",
                                            delta: 1
                                        }
                                    ]

                                    Item {
                                        id: navButton

                                        required property var modelData

                                        width: root.navButtonSize
                                        height: root.navButtonSize

                                        Rectangle {
                                            anchors.centerIn: parent
                                            width: root.navHighlightSize
                                            height: root.navHighlightSize
                                            radius: width / 2
                                            scale: navArea.pressed ? ComponentMaterial3Anim.scale.pressed : ComponentMaterial3Anim.sc("full")
                                            color: navArea.containsMouse ? root.alpha(colors.primary, cfg.stateOpacity.selected) : "transparent"

                                            Behavior on color {
                                                ColorAnimation {
                                                    duration: ComponentMaterial3Anim.duration.fast
                                                }
                                            }
                                            Behavior on scale {
                                                NumberAnimation {
                                                    duration: ComponentMaterial3Anim.duration.quick
                                                }
                                            }
                                        }

                                        Text {
                                            anchors.centerIn: parent
                                            text: navButton.modelData.glyph
                                            font.family: cfg.appearance.materialIconFont
                                            font.pixelSize: ccfg.navIconSize + cfg.spacing.tiny / 2
                                            color: navArea.containsMouse ? colors.primary : colors.surfaceVariantContent
                                        }

                                        MouseArea {
                                            id: navArea
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: root.shift(navButton.modelData.delta)
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // ---- weekday labels; today's column is tinted
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: root.gap

                        Repeater {
                            model: ["MO", "TU", "WE", "TH", "FR", "SA", "SU"]

                            Text {
                                required property string modelData
                                required property int index

                                Layout.preferredWidth: root.cellSize
                                horizontalAlignment: Text.AlignHCenter
                                text: modelData
                                font.family: cfg.fontFamily
                                font.pixelSize: ccfg.weekdaySize
                                font.weight: Font.DemiBold
                                font.letterSpacing: cfg.spacing.tiny / 5
                                color: root.onCurrentMonth && index === root.todayColumn ? colors.primary : root.alpha(colors.surfaceVariantContent, cfg.stateOpacity.dim)
                            }
                        }
                    }

                    // ---- day grid (always 6 rows so the card never changes height)
                    Grid {
                        id: grid

                        Layout.alignment: Qt.AlignHCenter
                        columns: root.columns
                        rowSpacing: root.gap
                        columnSpacing: root.gap

                        Repeater {
                            model: root.cellCount

                            Item {
                                id: dayCell

                                required property int index

                                readonly property var info: root.cells[index] ?? ({
                                        day: 0,
                                        isToday: false
                                    })
                                readonly property bool inMonth: info.day > 0
                                readonly property bool isToday: info.isToday
                                readonly property bool weekend: index % root.columns >= root.columns - 2
                                readonly property int dayNumber: inMonth ? info.day : new Date(root.viewYear, root.viewMonth, 1 - root.firstOffset + index).getDate()

                                width: root.cellSize
                                height: root.cellSize

                                // soft ring around today
                                Rectangle {
                                    anchors.centerIn: parent
                                    width: parent.width + cfg.spacing.tiny
                                    height: width
                                    radius: width / 2
                                    color: "transparent"
                                    border.width: ccfg.todayRingWidth
                                    border.color: root.alpha(colors.primary, cfg.stateOpacity.hoverStrong)
                                    visible: dayCell.isToday
                                }

                                Rectangle {
                                    anchors.fill: parent
                                    radius: ccfg.cellRadius
                                    scale: dayArea.pressed ? ComponentMaterial3Anim.scale.pressed : ComponentMaterial3Anim.sc("full")
                                    color: dayCell.isToday ? colors.primary : dayArea.containsMouse && dayCell.inMonth ? root.alpha(colors.surfaceContent, cfg.stateOpacity.focus) : "transparent"

                                    Behavior on color {
                                        ColorAnimation {
                                            duration: ComponentMaterial3Anim.duration.fast
                                        }
                                    }
                                    Behavior on scale {
                                        NumberAnimation {
                                            duration: ComponentMaterial3Anim.duration.quick
                                        }
                                    }
                                }

                                Text {
                                    anchors.centerIn: parent
                                    text: String(dayCell.dayNumber)
                                    font.family: cfg.fontFamily
                                    font.pixelSize: ccfg.daySize
                                    font.weight: dayCell.isToday ? Font.Bold : Font.Normal
                                    color: dayCell.isToday ? colors.primaryContent : !dayCell.inMonth ? root.alpha(colors.surfaceVariantContent, cfg.stateOpacity.disabled) : dayCell.weekend ? root.alpha(colors.surfaceContent, cfg.stateOpacity.soft) : colors.surfaceContent
                                }

                                MouseArea {
                                    id: dayArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    enabled: dayCell.inMonth
                                    onClicked: root.close()
                                }
                            }
                        }

                        SequentialAnimation {
                            id: monthSwap

                            NumberAnimation {
                                target: grid
                                property: "opacity"
                                to: cfg.stateOpacity.dim
                                duration: ComponentMaterial3Anim.duration.tiny
                            }
                            NumberAnimation {
                                target: grid
                                property: "opacity"
                                to: cfg.transparency.full
                                duration: ComponentMaterial3Anim.duration.normal
                                easing.type: ComponentMaterial3Anim.easing.outCubic
                            }
                        }
                    }

                    // ---- footer: today's date, doubles as "jump back" when browsing
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: ccfg.footerHeight
                        radius: cfg.radius.m
                        color: root.alpha(colors.primary, todayArea.containsMouse ? cfg.stateOpacity.selected : cfg.stateOpacity.tile)
                        border.width: pcfg.borderWidth
                        border.color: root.alpha(colors.primary, cfg.stateOpacity.accentBorder)

                        Behavior on color {
                            ColorAnimation {
                                duration: ComponentMaterial3Anim.duration.fast
                            }
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: cfg.spacing.small
                            anchors.rightMargin: cfg.spacing.medium + cfg.spacing.tiny / 2
                            spacing: cfg.spacing.medium

                            Rectangle {
                                Layout.preferredWidth: cfg.typography.headlineSmall.size + cfg.spacing.small
                                Layout.preferredHeight: cfg.typography.headlineSmall.size + cfg.spacing.small
                                radius: cfg.radius.s
                                color: root.alpha(colors.primary, cfg.stateOpacity.selected)

                                Text {
                                    anchors.centerIn: parent
                                    text: "󰃶"
                                    font.family: cfg.appearance.materialIconFont
                                    font.pixelSize: cfg.typography.cardTitle.size
                                    color: colors.primary
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 0

                                Text {
                                    text: root.onCurrentMonth ? "TODAY" : "BACK TO TODAY"
                                    font.family: cfg.fontFamily
                                    font.pixelSize: cfg.typography.caption.size
                                    font.weight: Font.DemiBold
                                    font.letterSpacing: cfg.spacing.tiny / 5
                                    color: root.alpha(colors.primary, cfg.stateOpacity.focusRing)
                                }

                                Text {
                                    text: ServiceTime.format("dddd, d MMMM")
                                    font.family: cfg.fontFamily
                                    font.pixelSize: cfg.typography.titleSmall.size
                                    font.weight: Font.DemiBold
                                    color: colors.surfaceContent
                                }
                            }

                            Text {
                                visible: !root.onCurrentMonth
                                text: root.viewingPast ? "󰅂" : "󰅁"
                                font.family: cfg.appearance.materialIconFont
                                font.pixelSize: cfg.typography.heading.size
                                color: colors.primary
                            }
                        }

                        MouseArea {
                            id: todayArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: root.onCurrentMonth ? Qt.ArrowCursor : Qt.PointingHandCursor
                            onClicked: root.goToday()
                        }
                    }
                }
            }
        }
    }

    IpcHandler {
        target: "calendar"

        function toggle() {
            if (root.isOpen)
                root.close();
            else
                ServiceShellState.show("calendar");
        }
    }
}
