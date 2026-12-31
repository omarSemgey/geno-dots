import QtQuick 6.10
import QtQuick.Layouts 6.10
import Quickshell.Services.Notifications
import "../.."

// One notification popup card as a plain Item, so it can be embedded anywhere (including previews).
// With interactive: false nothing here changes the real notification model or reacts to input.
Item {
    id: root

    property var colors: ServiceColors
    readonly property var cfg: Config
    readonly property var ncfg: cfg.notifications
    readonly property var notifs: ServiceNotifs
    readonly property real swipeThreshold: ncfg.swipeThreshold

    property bool interactive: true
    property var notification: null

    width: ncfg.popupWidth
    height: cardWrapper.height * collapse
    clip: true

    // Same approach as the WiFi/Bluetooth panels: let a Behavior smooth every
    // height change instead of hand-animating a multiplier. The Column then
    // glides siblings to their new positions with no competing animations.
    // Zero by default so a delegate that the Repeater recreates for an
    // already-shown notification snaps to full height instead of re-growing.
    property int heightAnimDuration: 0

    Behavior on height {
        NumberAnimation {
            duration: root.heightAnimDuration
            easing.type: ComponentMaterial3Anim.presets.standard.easing
        }
    }

    property bool isVisible: true
    property bool isHovered: false
    property bool isDragging: false
    readonly property bool isExpanded: notification?.expanded ?? false
    property bool userDismissed: false
    property string exitReason: ""
    property real dragX: 0
    property real timeoutProgress: 1.0
    // Start collapsed so a freshly created delegate adds zero height to the
    // Column. Otherwise it appears at full height for a frame and shoves every
    // sibling down before collapse snaps it back to zero — the visible jitter.
    property real collapse: 0

    property real entryScale: 0.92
    property real entryY: -12
    property real entryOpacity: 0

    property bool componentReady: false

    function _urgencyColor(u) {
        if (u === NotificationUrgency.Critical)
            return colors.error;
        if (u === NotificationUrgency.Low)
            return colors.surfaceVariantContent;
        return colors.primary;
    }

    function finish() {
        if (!root.interactive)
            return;
        root.notifs.finishPopupExit(notification, exitReason);
    }

    // State-machine decisions belong to ServiceNotifs. The view just asks
    // for an exit and plays the matching animation when the service confirms.
    function requestExit(reason) {
        if (!root.interactive || !notification)
            return;
        root.notifs.requestPopupExit(notification, reason);
    }

    function playExit(reason) {
        if (!isVisible)
            return;
        isVisible = false;
        exitReason = reason;
        userDismissed = reason === "dismiss" || reason === "swipe-right" || reason === "swipe-left";
        entranceAnim.stop();
        snapBack.stop();
        progressAnim.stop();
        heightAnimDuration = ComponentMaterial3Anim.feature.notificationExit;
        collapse = 0;

        if (reason === "swipe-right")
            exitRight.start();
        else if (reason === "swipe-left")
            exitLeft.start();
        else
            dismissAnim.start();
    }

    Connections {
        target: ServiceNotifs

        function onPopupExitRequested(notif, reason) {
            if (root.interactive && notif === notification)
                root.playExit(reason);
        }
    }

    function dismiss() {
        root.requestExit("dismiss");
    }

    function expire() {
        root.requestExit("expire");
    }

    function swipeDismiss(direction) {
        root.requestExit(direction > 0 ? "swipe-right" : "swipe-left");
    }

    // A Repeater can hand an existing delegate a different notification when
    // rows are inserted. Animate each notification exactly once, whether that
    // happens at construction or on a later reassignment.
    function maybeAnimate() {
        if (!root.componentReady || !notification)
            return;

        // The flag lives on the service-owned notification, so this works
        // whether the Repeater creates a fresh item or reuses an existing one.
        if (root.interactive && root.notifs.markPopupShown(notification)) {
            heightAnimDuration = ComponentMaterial3Anim.feature.notificationEntry;
            collapse = 1;
            entranceAnim.start();
            return;
        }

        heightAnimDuration = 0;
        entryScale = 1.0;
        entryY = 0;
        entryOpacity = 1.0;
        collapse = 1.0;
    }

    Component.onCompleted: {
        root.componentReady = true;
        root.maybeAnimate();
    }
    onNotificationChanged: root.maybeAnimate()

    onIsHoveredChanged: root.notifs.setPopupPaused(notification, isHovered || isDragging)

    onIsDraggingChanged: root.notifs.setPopupPaused(notification, isHovered || isDragging)

    ParallelAnimation {
        id: entranceAnim

        NumberAnimation {
            target: root
            property: "entryOpacity"
            from: 0
            to: 1.0
            duration: ComponentMaterial3Anim.feature.notificationEntry
            easing.type: ComponentMaterial3Anim.presets.standard.easing
        }
        NumberAnimation {
            target: root
            property: "entryScale"
            from: 0.92
            to: 1.0
            duration: ComponentMaterial3Anim.feature.notificationEntry
            easing.type: ComponentMaterial3Anim.presets.standard.easing
        }
        NumberAnimation {
            target: root
            property: "entryY"
            from: -12
            to: 0
            duration: ComponentMaterial3Anim.feature.notificationEntry
            easing.type: ComponentMaterial3Anim.presets.standard.easing
        }
    }

    SequentialAnimation {
        id: exitRight

        ParallelAnimation {
            NumberAnimation {
                target: root
                property: "dragX"
                to: root.ncfg.popupWidth + 60
                duration: ComponentMaterial3Anim.feature.notificationExit
                easing.type: ComponentMaterial3Anim.presets.spatial.exitEasing
            }
            NumberAnimation {
                target: root
                property: "entryOpacity"
                to: 0
                duration: ComponentMaterial3Anim.feature.notificationExit
                easing.type: ComponentMaterial3Anim.presets.micro.exitEasing
            }
        }
        ScriptAction {
            script: root.finish()
        }
    }

    SequentialAnimation {
        id: exitLeft

        ParallelAnimation {
            NumberAnimation {
                target: root
                property: "dragX"
                to: -(root.ncfg.popupWidth + 60)
                duration: ComponentMaterial3Anim.feature.notificationExit
                easing.type: ComponentMaterial3Anim.presets.spatial.exitEasing
            }
            NumberAnimation {
                target: root
                property: "entryOpacity"
                to: 0
                duration: ComponentMaterial3Anim.feature.notificationExit
                easing.type: ComponentMaterial3Anim.presets.micro.exitEasing
            }
        }
        ScriptAction {
            script: root.finish()
        }
    }

    SequentialAnimation {
        id: dismissAnim

        ParallelAnimation {
            NumberAnimation {
                target: root
                property: "entryScale"
                to: 0.88
                duration: ComponentMaterial3Anim.feature.notificationExit
                easing.type: ComponentMaterial3Anim.presets.spatial.exitEasing
            }
            NumberAnimation {
                target: root
                property: "entryOpacity"
                to: 0
                duration: ComponentMaterial3Anim.feature.notificationExit
                easing.type: ComponentMaterial3Anim.presets.micro.exitEasing
            }
        }
        ScriptAction {
            script: root.finish()
        }
    }

    NumberAnimation {
        id: snapBack
        target: root
        property: "dragX"
        to: 0
        duration: ComponentMaterial3Anim.presets.spatial.duration
        easing.type: ComponentMaterial3Anim.presets.emphasized.easing
        easing.overshoot: 1.3
    }

    NumberAnimation {
        id: progressAnim
        target: root
        property: "timeoutProgress"
        from: 1.0
        to: 0
        duration: root.notifs.timeoutFor(notification)
        easing.type: Easing.Linear
        running: root.interactive && root.isVisible && duration > 0
        paused: notification?.popupPaused ?? false
        onFinished: root.expire()
    }

    Item {
        id: cardWrapper
        width: parent.width
        height: cardBg.height
        x: root.dragX
        scale: root.entryScale
        opacity: root.entryOpacity
        transformOrigin: Item.Top
        rotation: root.dragX * root.ncfg.dragRotation
        transform: Translate {
            y: root.entryY
        }

        Rectangle {
            anchors.fill: cardBg
            radius: cardBg.radius
            visible: Math.abs(root.dragX) > 20
            opacity: Math.min(root.ncfg.swipeOpacityCap, Math.abs(root.dragX) / (root.ncfg.popupWidth * root.swipeThreshold * root.ncfg.swipeOpacityFactor))
            color: root.dragX > 0 ? Qt.rgba(colors.error.r, colors.error.g, colors.error.b, Appearance.stateOpacity.whisper) : Qt.rgba(colors.primary.r, colors.primary.g, colors.primary.b, Appearance.stateOpacity.whisper)

            Text {
                anchors.centerIn: parent
                text: root.dragX > 0 ? "󰅖" : "󰄬"
                font.family: Appearance.materialIconFont
                font.pixelSize: Appearance.font.display
                color: root.dragX > 0 ? colors.error : colors.primary
                opacity: Appearance.stateOpacity.muted
            }
        }

        ComponentElevation {
            target: cardBg
            level: root.isHovered ? 3 : 2
            radius: cardBg.radius
            shadowColor: Qt.rgba(colors.shadow.r, colors.shadow.g, colors.shadow.b, root.isHovered ? Appearance.stateOpacity.hoverStrong : Appearance.stateOpacity.dragged)
        }

        Rectangle {
            id: cardBg
            width: parent.width
            height: contentCard.implicitHeight + root.ncfg.padding * 2 + 2
            radius: root.ncfg.cornerRadius
            color: Qt.rgba(colors.background.r, colors.background.g, colors.background.b, root.ncfg.opacity)

            border.width: Appearance.border.standard
            border.color: {
                if (root.isHovered)
                    return Qt.rgba(colors.primary.r, colors.primary.g, colors.primary.b, Appearance.stateOpacity.border);
                if (root.notification && root.notification.urgency === NotificationUrgency.Critical)
                    return Qt.rgba(colors.error.r, colors.error.g, colors.error.b, Appearance.stateOpacity.border);
                return colors.outlineVariant;
            }

            Behavior on border.color {
                ColorAnimation {
                    duration: ComponentMaterial3Anim.presets.emphasized.duration
                    easing.type: ComponentMaterial3Anim.presets.standard.easing
                }
            }

            Rectangle {
                anchors.fill: parent
                radius: parent.radius
                color: colors.surfaceContent
                opacity: root.isHovered && !root.isDragging ? Appearance.stateOpacity.indicator : 0

                Behavior on opacity {
                    NumberAnimation {
                        duration: ComponentMaterial3Anim.presets.standard.duration
                        easing.type: ComponentMaterial3Anim.presets.standard.easing
                    }
                }
            }

            Rectangle {
                anchors.fill: parent
                radius: parent.radius
                z: -1
                visible: root.notification && root.notification.urgency !== NotificationUrgency.Normal
                color: {
                    if (!root.notification)
                        return "transparent";
                    const c = root._urgencyColor(root.notification.urgency);
                    return Qt.rgba(c.r, c.g, c.b, root.notification.urgency === NotificationUrgency.Critical ? Appearance.stateOpacity.hover : Appearance.stateOpacity.faintest);
                }
            }

            Rectangle {
                id: progressTrack
                anchors {
                    bottom: parent.bottom
                    left: parent.left
                    right: parent.right
                    bottomMargin: root.ncfg.appNameBottomMargin
                    leftMargin: root.ncfg.padding + 2
                    rightMargin: root.ncfg.padding + 2
                }
                height: root.ncfg.progressHeight
                radius: root.ncfg.progressRadius
                color: Qt.rgba(colors.surfaceContent.r, colors.surfaceContent.g, colors.surfaceContent.b, Appearance.stateOpacity.faintest)
                visible: root.isVisible && !root.isHovered
                clip: true

                Rectangle {
                    anchors {
                        left: parent.left
                        top: parent.top
                        bottom: parent.bottom
                    }
                    width: progressTrack.width * root.timeoutProgress
                    radius: parent.radius
                    color: {
                        if (!root.notification)
                            return "transparent";
                        const c = root._urgencyColor(root.notification.urgency);
                        return Qt.rgba(c.r, c.g, c.b, Appearance.stateOpacity.selectedBorder);
                    }
                }
            }

            MouseArea {
                id: gestureArea
                anchors.fill: parent
                enabled: root.isVisible && root.interactive
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton

                property real startX: 0
                property bool gestureStarted: false
                property real scrollAccum: 0
                property bool isScrolling: false

                onEntered: root.isHovered = true
                onExited: {
                    if (!pressed && !isScrolling)
                        root.isHovered = false;
                }

                onWheel: wheel => {
                    if (Math.abs(wheel.angleDelta.x) > Math.abs(wheel.angleDelta.y)) {
                        wheel.accepted = true;
                        snapBack.stop();
                        scrollAccum += wheel.angleDelta.x * 0.5;
                        root.dragX = scrollAccum;
                        isScrolling = true;
                        root.isDragging = true;
                        scrollTimer.restart();

                        const thresh = root.ncfg.popupWidth * root.swipeThreshold;
                        if (Math.abs(scrollAccum) > thresh) {
                            scrollTimer.stop();
                            isScrolling = false;
                            root.isDragging = false;
                            root.swipeDismiss(scrollAccum);
                            scrollAccum = 0;
                        }
                    }
                }

                Timer {
                    id: scrollTimer
                    interval: Config.timing.gestureSettle
                    onTriggered: {
                        gestureArea.isScrolling = false;
                        root.isDragging = false;
                        if (!gestureArea.containsMouse)
                            root.isHovered = false;

                        const thresh = root.ncfg.popupWidth * root.swipeThreshold;
                        if (Math.abs(gestureArea.scrollAccum) > thresh)
                            root.swipeDismiss(gestureArea.scrollAccum);
                        else
                            snapBack.start();
                        gestureArea.scrollAccum = 0;
                    }
                }

                onPressed: mouse => {
                    snapBack.stop();
                    startX = mouse.x;
                    gestureStarted = false;
                    root.isDragging = false;
                    scrollAccum = 0;
                }

                onPositionChanged: mouse => {
                    if (!pressed)
                        return;
                    const dx = mouse.x - startX;
                    if (!gestureStarted && Math.abs(dx) > 10) {
                        gestureStarted = true;
                        root.isDragging = true;
                    }
                    if (root.isDragging)
                        root.dragX = dx * 0.8;
                }

                onReleased: mouse => {
                    root.isDragging = false;
                    if (!containsMouse)
                        root.isHovered = false;

                    const thresh = root.ncfg.popupWidth * root.swipeThreshold;
                    if (Math.abs(root.dragX) > thresh)
                        root.swipeDismiss(root.dragX);
                    else
                        snapBack.start();
                }

                onClicked: mouse => {
                    if (!root.interactive)
                        return;
                    if (mouse.button === Qt.RightButton) {
                        root.dismiss();
                    } else if (!gestureStarted) {
                        const acts = root.notification ? root.notification.actions : null;
                        if (acts && acts.length === 1) {
                            root.notifs.invokeAction(acts[0].identifier, root.notification);
                            root.dismiss();
                        } else {
                            root.notifs.setExpanded(root.notification, !root.isExpanded);
                        }
                    }
                }
            }

            ComponentNotificationCard {
                id: contentCard
                anchors {
                    left: parent.left
                    right: parent.right
                    top: parent.top
                    margins: root.ncfg.padding
                    topMargin: root.ncfg.padding + 2
                }
                colors: root.colors
                notification: root.notification
                showCloseButton: true
                showTimestamp: false
                showActions: true
                showBody: true
                showAppIcon: true
                bodyMaxLines: root.isExpanded ? 200 : 6
                bodyExpanded: root.isExpanded
            }

            // Swallows clicks in previews, including the action buttons inside ComponentNotificationCard.
            MouseArea {
                anchors.fill: parent
                visible: !root.interactive
                enabled: !root.interactive
            }
        }
    }
}
