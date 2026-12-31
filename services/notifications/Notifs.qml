pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications

import "../.."

// Owns all notification data and popup state-machine decisions. Views only
// render and animate; they never own timers or dismiss logic.
Singleton {
    id: root

    signal popupExitRequested(var notif, string reason)

    property var notifications: []

    readonly property var notificationMap: ({})
    readonly property int maxNotifications: Math.max(1, Config.notifications.historyLimit)

    readonly property alias popupModel: popupModel
    ListModel {
        id: popupModel
    }

    property bool dnd: false
    property double lastReadAt: 0
    property double now: Date.now()
    property int lastReplacementId: -1
    property var lastReplacementNotification: null

    readonly property var recentNotifications: notifications

    readonly property string defaultSound: Config.paths.notifDefaultSound

    readonly property string namedSoundScript: "IFS=:; for d in ${XDG_DATA_DIRS:-}; do" + " for ext in oga ogg wav mp3; do" + " f=\"$d/sounds/freedesktop/stereo/$1.$ext\";" + " [ -r \"$f\" ] && exec ffplay -nodisp -autoexit -loglevel quiet \"$f\";" + " done;" + " done;" + " exec ffplay -nodisp -autoexit -loglevel quiet \"$2\""

    function _hintValue(hints, key) {
        if (!hints)
            return "";
        const value = hints[key];
        if (value === undefined || value === null)
            return "";
        if (typeof value === "object" && "variant" in value)
            return String(value.variant);
        return String(value);
    }

    function _suppressSound(hints) {
        const value = _hintValue(hints, "suppress-sound").toLowerCase();
        return value === "true" || value === "1" || value === "yes";
    }

    // Apps that provide their own sound hint win; otherwise the configured
    // fallback plays. Nothing runs for suppressed sounds or DND notifications.
    function playSoundFor(notif) {
        const hints = notif?.hints;
        if (_suppressSound(hints))
            return;
        const file = _hintValue(hints, "sound-file");
        const name = _hintValue(hints, "sound-name");
        if (file.length > 0) {
            if (!soundProc.running)
                soundProc.exec(["ffplay", "-nodisp", "-autoexit", "-loglevel", "quiet", file]);
            return;
        }
        if (name.length > 0) {
            if (!namedSoundProc.running)
                namedSoundProc.exec(["sh", "-c", root.namedSoundScript, "sh", name, root.defaultSound]);
            return;
        }
        if (!soundProc.running)
            soundProc.exec(["ffplay", "-nodisp", "-autoexit", "-loglevel", "quiet", root.defaultSound]);
    }

    Process {
        id: soundProc
    }

    Process {
        id: namedSoundProc
    }

    Timer {
        interval: Config.services.polling.notifications
        repeat: true
        running: root.notifications.length > 0
        onTriggered: root.now = Date.now()
    }

    function _removePopupRow(id) {
        for (let i = 0; i < popupModel.count; i++) {
            if (popupModel.get(i).nid === id) {
                popupModel.remove(i);
                return;
            }
        }
    }

    function _release(wrapper) {
        if (!wrapper)
            return;
        _removePopupRow(wrapper.notifId);
        if (notificationMap[wrapper.notifId] === wrapper)
            delete notificationMap[wrapper.notifId];
        wrapper.destroy();
    }

    // Config-driven timeout: a positive server timeout wins. D-Bus uses -1 for
    // "server default" and 0 for "no hint"; both fall back to user.json.
    function timeoutFor(notif) {
        if (!notif)
            return 0;
        const t = Number(notif.expireTimeout ?? 0);
        return t > 0 ? t : Number(Config.notifications.timeoutMs);
    }

    // Returns true if the notification should be kept by NotificationServer.
    // In DND, non-critical notifications are rejected before tracking so they
    // are immediately dismissed and never appear in popups or history.
    function addNotification(notif) {
        if (dnd && notif.urgency !== NotificationUrgency.Critical) {
            if (notif.tracked)
                notif.tracked = false;
            return false;
        }
        root.playSoundFor(notif);
        let replacementId = -1;
        if (notif.hints && notif.hints["replacementId"] !== undefined)
            replacementId = notif.hints["replacementId"];

        if (replacementId !== -1 && replacementId === lastReplacementId && lastReplacementNotification) {
            const old = lastReplacementNotification;
            notifications = notifications.filter(n => n !== old);
            _release(old);
        }

        if (replacementId !== -1)
            lastReplacementId = replacementId;
        else {
            lastReplacementId = -1;
            lastReplacementNotification = null;
        }

        const wrapper = notifComponent.createObject(root, {
            notification: notif
        });
        if (!wrapper)
            return false;
        const existing = notificationMap[wrapper.notifId];
        if (existing && existing !== wrapper) {
            notifications = notifications.filter(n => n !== existing);
            _release(existing);
        }

        notificationMap[wrapper.notifId] = wrapper;
        notifications = [wrapper, ...notifications];
        // Set popup state before the Repeater can create the delegate.
        wrapper.beginPopup();
        popupModel.insert(0, {
            nid: wrapper.notifId
        });

        if (replacementId !== -1)
            lastReplacementNotification = wrapper;

        if (notifications.length > maxNotifications) {
            const removed = notifications.slice(maxNotifications);
            notifications = notifications.slice(0, maxNotifications);
            removed.forEach(r => _release(r));
        }

        return true;
    }

    // The service decides when a popup leaves; the view only plays the exit
    // animation and calls finishPopupExit() when it is done.
    function requestPopupExit(notif, reason) {
        if (!notif || notif.popupExiting || !notif.popupVisible)
            return;
        notif.popupExiting = true;
        notif.dismissReason = reason ?? "hide";
        popupExitRequested(notif, notif.dismissReason);
    }

    function finishPopupExit(notif, reason) {
        if (!notif)
            return;
        notif.popupExiting = false;
        const isDismiss = reason === "dismiss" || String(reason ?? "").startsWith("swipe");
        if (isDismiss)
            root.dismissNotification(notif, "dismiss");
        else
            root.hidePopup(notif, reason === "expire" ? "expired" : "hide");
    }

    function setPopupPaused(notif, paused) {
        if (!notif || !notif.popupVisible)
            return;
        const next = !!paused;
        if (notif.popupPaused === next)
            return;
        notif.popupPaused = next;
        if (next)
            notif.pauseTimeout();
        else
            notif.resumeTimeout();
    }

    // Called once per notification by the view, so Repeater reuse cannot
    // re-trigger the entrance animation for an already-shown popup.
    function markPopupShown(notif) {
        if (!notif || notif.popupShown)
            return false;
        notif.popupShown = true;
        notif.hasAnimated = true;
        return true;
    }

    function setExpanded(notif, expanded) {
        if (notif)
            notif.expanded = !!expanded;
    }

    function dismissNotification(notif, reason) {
        if (!notif)
            return;
        notif.dismissReason = reason ?? "dismiss";
        notif.popupVisible = false;
        notif.popupExiting = false;
        notif.dismissed = true;
        _removePopupRow(notif.notifId);
        if (notif.notification)
            notif.notification.dismiss();
    }

    function hidePopup(notif, reason) {
        if (!notif)
            return;
        notif.dismissReason = reason ?? "hide";
        notif.popupVisible = false;
        notif.popupExiting = false;
        _removePopupRow(notif.notifId);
    }

    function deleteNotification(notif) {
        if (!notif)
            return;
        if (notif === lastReplacementNotification) {
            lastReplacementNotification = null;
            lastReplacementId = -1;
        }

        notifications = notifications.filter(n => n !== notif);
        _release(notif);
    }

    function clearAll() {
        popupModel.clear();

        const old = notifications;
        notifications = [];

        for (const k in notificationMap)
            delete notificationMap[k];

        old.forEach(n => {
            if (!n)
                return;
            if (n.notification)
                n.notification.dismiss();
            n.destroy();
        });

        lastReplacementId = -1;
        lastReplacementNotification = null;

        markAllRead();
    }

    function markAllRead() {
        lastReadAt = Date.now();
        notifications.forEach(n => {
            if (n)
                n.read = true;
        });
    }

    function markRead(notif) {
        if (notif)
            notif.read = true;
    }

    function closeNotification(notif) {
        root.dismissNotification(notif);
    }

    // Turning DND on wipes existing history; while on, NotificationServer
    // discards non-critical notifications instead of tracking them.
    function setDnd(enabled) {
        dnd = !!enabled;
        if (dnd)
            clearAll();
    }

    function toggleDnd() {
        setDnd(!dnd);
    }

    function _actionsToArray(actions) {
        let out = [];
        if (!actions)
            return out;

        for (let i = 0; i < actions.length; i++) {
            const action = actions[i];
            if (!action)
                continue;
            out.push({
                identifier: action.identifier,
                text: action.text,
                invoke: () => action.invoke()
            });
        }

        return out;
    }

    // Single invocation API used by every notification surface. `notif` may be
    // a service wrapper; the raw notification is used as a fallback.
    function invokeAction(id, notif) {
        if (!notif || !id)
            return false;
        const actions = notif.actions ?? [];
        for (const action of actions) {
            if (action.identifier === id) {
                action.invoke();
                return true;
            }
        }
        const raw = notif.notification;
        if (raw && raw.actions) {
            for (const action of raw.actions) {
                if (action.identifier === id) {
                    action.invoke();
                    return true;
                }
            }
        }
        return false;
    }

    component Notif: Item {
        id: notifWrapper

        property var notification

        property string notifId: ""
        property string replacesId: ""

        property string summary: ""
        property string body: ""
        property string appName: ""
        property string appIcon: ""
        property string desktopEntry: ""
        property string image: ""
        property string category: ""
        property int urgency: NotificationUrgency.Normal
        property int expireTimeout: 0
        property var actions: []

        property bool popupVisible: false
        property bool dismissed: false
        property bool read: false
        property bool hasAnimated: false
        property bool popupShown: false
        property bool popupExiting: false
        property bool popupPaused: false
        property string dismissReason: ""
        property bool expanded: false

        property int remainingTimeoutMs: 0
        property double timerStartedAt: 0

        property double timestamp: Date.now()

        readonly property string timeString: {
            const diff = Math.max(0, root.now - timestamp);
            const minutes = Math.floor(diff / 60000);

            if (minutes < 1)
                return "Just now";
            if (minutes < 60)
                return minutes + "m ago";

            const hours = Math.floor(minutes / 60);
            if (hours < 24)
                return hours + "h ago";

            return Math.floor(hours / 24) + "d ago";
        }

        function beginPopup() {
            popupVisible = true;
            popupExiting = false;
            popupPaused = false;
            popupShown = false;
            hasAnimated = false;
            dismissReason = "";
            expanded = false;
            remainingTimeoutMs = root.timeoutFor(notifWrapper);
            startTimeout();
        }

        function startTimeout() {
            if (dismissed || !popupVisible || popupPaused || popupExiting)
                return;
            if (remainingTimeoutMs <= 0) {
                expireTimer.stop();
                return;
            }
            expireTimer.interval = remainingTimeoutMs;
            timerStartedAt = Date.now();
            expireTimer.restart();
        }

        function pauseTimeout() {
            if (!expireTimer.running)
                return;
            remainingTimeoutMs = Math.max(1, remainingTimeoutMs - (Date.now() - timerStartedAt));
            expireTimer.stop();
        }

        function resumeTimeout() {
            if (dismissed || !popupVisible || popupPaused || popupExiting)
                return;
            if (remainingTimeoutMs <= 0) {
                root.requestPopupExit(notifWrapper, "expire");
                return;
            }
            expireTimer.interval = remainingTimeoutMs;
            timerStartedAt = Date.now();
            expireTimer.restart();
        }

        Timer {
            id: expireTimer
            onTriggered: root.requestPopupExit(notifWrapper, "expire")
        }

        Component.onCompleted: {
            if (!notification)
                return;
            notifId = `${notification.id}`;

            if (notification.hints && notification.hints["replacementId"] !== undefined)
                replacesId = `${notification.hints["replacementId"]}`;

            summary = notification.summary ?? "";
            body = notification.body ?? "";
            appName = notification.appName ?? "";
            appIcon = notification.appIcon ?? "";
            desktopEntry = notification.desktopEntry ?? "";
            image = notification.image || "";
            urgency = notification.urgency;
            expireTimeout = Number(notification.expireTimeout ?? 0);
            actions = root._actionsToArray(notification.actions);

            read = timestamp <= root.lastReadAt;
        }

        function invokeAction(id) {
            return root.invokeAction(id, notifWrapper);
        }

        function close() {
            root.dismissNotification(notifWrapper);
        }
    }

    Component {
        id: notifComponent
        Notif {}
    }

    IpcHandler {
        target: "dnd"

        function toggle(): void {
            root.toggleDnd();
        }
        function enable(): void {
            root.setDnd(true);
        }
        function disable(): void {
            root.setDnd(false);
        }
        function status(): bool {
            return root.dnd;
        }
    }
}
