pragma Singleton

import QtQuick
import Quickshell

import "../.."

Singleton {
    id: root

    SystemClock {
        id: clock
        precision: SystemClock.Seconds
    }

    property alias enabled: clock.enabled

    // Shared colon blink: the bar clock and the control-center clock both read
    // this instead of owning duplicate timers. The same tick refreshes the
    // calendar's service-owned date state without rebuilding the grid.
    property bool colonVisible: true

    Timer {
        interval: Config.bar.clock.colonBlinkInterval
        running: true
        repeat: true
        onTriggered: {
            root.colonVisible = !root.colonVisible;
            root.syncCalendar();
        }
    }

    // SystemClock.date can be undefined or invalid until its first tick. Every
    // consumer goes through this helper so Qt never sees an unusable date.
    function currentDate() {
        const d = clock.date;
        if (d && typeof d.getFullYear === "function" && Number.isFinite(d.getTime()))
            return d;
        return new Date();
    }

    function format(fmt: string): string {
        const when = root.currentDate();
        if (fmt !== "h")
            return Qt.formatDateTime(when, fmt);
        let fullTime = Qt.formatDateTime(when, "h AP");
        let hourOnly = fullTime.split(" ")[0];
        return hourOnly;
    }

    function today(): date {
        return root.currentDate();
    }

    function dayStamp(): string {
        return Qt.formatDate(root.currentDate(), "yyyy-MM-dd");
    }

    function monthName(year: int, month: int): string {
        return Qt.formatDateTime(new Date(year, month, 1), "MMMM");
    }

    function monthLabel(year: int, month: int): string {
        return Qt.formatDateTime(new Date(year, month, 1), "MMMM yyyy");
    }

    // Monday-first 6x7 grid. Every cell is a complete descriptor so the view
    // only renders it: `day` is 0 outside the month, `dayNumber` is the real
    // day-of-month (including neighbouring months) and `weekend` is column 6/7.
    function monthCells(year: int, month: int): var {
        const now = root.currentDate();
        const lead = (new Date(year, month, 1).getDay() + 6) % 7;
        const count = new Date(year, month + 1, 0).getDate();
        const todayYear = now.getFullYear();
        const todayMonth = now.getMonth();
        const todayDate = now.getDate();
        const cells = [];
        for (let i = 0; i < 42; i++) {
            const n = i - lead + 1;
            const inMonth = n >= 1 && n <= count;
            cells.push({
                day: inMonth ? n : 0,
                dayNumber: new Date(year, month, n).getDate(),
                inMonth: inMonth,
                weekend: i % 7 >= 5,
                isToday: inMonth && year === todayYear && month === todayMonth && n === todayDate
            });
        }
        return cells;
    }

    function shiftMonth(year: int, month: int, delta: int): var {
        const d = new Date(year, month + delta, 1);
        return {
            year: d.getFullYear(),
            month: d.getMonth()
        };
    }

    function isCurrentMonth(year: int, month: int): bool {
        const t = root.currentDate();
        return year === t.getFullYear() && month === t.getMonth();
    }

    function isPastMonth(year: int, month: int): bool {
        const t = root.currentDate();
        return year * 12 + month < t.getFullYear() * 12 + t.getMonth();
    }

    function todayColumn(): int {
        return (root.currentDate().getDay() + 6) % 7;
    }

    // ---- Calendar view state -------------------------------------------
    // These are service-owned values rather than construction-time bindings:
    // the popup only reads them and forwards navigation. The clock tick keeps
    // today-related values fresh, and the grid is rebuilt only when the viewed
    // month or the calendar day changes.
    property int calendarYear: 0
    property int calendarMonth: 0
    property string calendarDayStamp: ""
    property string calendarBuiltStamp: ""
    property var calendarCells: []

    property bool calendarOnCurrentMonth: true
    property bool calendarViewingPast: false
    property int calendarTodayColumn: 0
    property string calendarMonthName: ""
    property string calendarDateLabel: ""
    property string calendarFooterLabel: "TODAY"
    property string calendarReturnGlyph: "󰅂"

    function refreshCalendarDerived() {
        root.calendarOnCurrentMonth = root.isCurrentMonth(root.calendarYear, root.calendarMonth);
        root.calendarViewingPast = root.isPastMonth(root.calendarYear, root.calendarMonth);
        root.calendarTodayColumn = root.todayColumn();
        root.calendarMonthName = root.monthName(root.calendarYear, root.calendarMonth);
        root.calendarFooterLabel = root.calendarOnCurrentMonth ? "TODAY" : "BACK TO TODAY";
        root.calendarReturnGlyph = root.calendarViewingPast ? "󰅂" : "󰅁";
    }

    function rebuildCalendar() {
        root.calendarCells = root.monthCells(root.calendarYear, root.calendarMonth);
        root.calendarBuiltStamp = root.calendarDayStamp;
    }

    function syncCalendar() {
        const now = root.currentDate();
        const stamp = Qt.formatDate(now, "yyyy-MM-dd");
        const changedDay = stamp !== root.calendarDayStamp;
        root.calendarDayStamp = stamp;
        root.calendarDateLabel = Qt.formatDateTime(now, "dddd, d MMMM");
        root.refreshCalendarDerived();
        if (changedDay || root.calendarBuiltStamp !== stamp)
            root.rebuildCalendar();
    }

    function resetCalendar() {
        const now = root.currentDate();
        root.calendarYear = now.getFullYear();
        root.calendarMonth = now.getMonth();
        root.syncCalendar();
    }

    function shiftCalendar(delta: int) {
        const next = root.shiftMonth(root.calendarYear, root.calendarMonth, delta);
        root.calendarYear = next.year;
        root.calendarMonth = next.month;
        root.syncCalendar();
    }

    onCalendarYearChanged: {
        root.refreshCalendarDerived();
        root.rebuildCalendar();
    }

    onCalendarMonthChanged: {
        root.refreshCalendarDerived();
        root.rebuildCalendar();
    }

    Component.onCompleted: {
        const now = root.currentDate();
        root.calendarYear = now.getFullYear();
        root.calendarMonth = now.getMonth();
        root.calendarDayStamp = Qt.formatDate(now, "yyyy-MM-dd");
        root.refreshCalendarDerived();
        root.rebuildCalendar();
    }
}
