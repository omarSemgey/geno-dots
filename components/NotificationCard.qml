import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import Quickshell.Services.Notifications
import ".."

Item {
    id: root

    property var colors: ServiceColors
    required property var notification

    property bool showCloseButton: true
    property bool showTimestamp: false
    property bool showUnreadDot: false
    property bool showActions: true
    property bool showBody: true
    property bool showAppIcon: true
    property int bodyMaxLines: 3
    property bool bodyExpanded: false

    // Any real image uses the full avatar size, regardless of which app sent
    // it (WhatsApp Web reports itself as the browser). Only our own status
    // glyphs and notifications with no image use the smaller glyph size.
    readonly property bool hasRealImage: root.statusGlyph.length === 0 && !!root.notification?.image

    readonly property int avatarSize: root.hasRealImage ? root.cfg.notifications.iconSize + 12 : root.cfg.notifications.glyphContainerSize

    property color primary: colors.primary
    property color surfaceContent: colors.surfaceContent
    property color surfaceVariantContent: colors.surfaceVariantContent
    property color error: colors.error
    readonly property var cfg: Config
    readonly property string statusGlyph: {
        const n = root.notification;
        return root.iconGlyph(n?.image ?? "") || root.iconGlyph(n?.appIcon ?? "");
    }

    function urgencyColor() {
        if (!notification)
            return primary;

        switch (notification.urgency) {
        case NotificationUrgency.Critical:
            return error;
        case NotificationUrgency.Low:
            return Qt.rgba(surfaceContent.r, surfaceContent.g, surfaceContent.b, Appearance.stateOpacity.muted);
        default:
            return primary;
        }
    }

    function iconSource(icon) {
        if (!icon)
            return "";

        if (icon.startsWith("/") || icon.startsWith("file://"))
            return icon;

        return "image://icon/" + icon;
    }

    // NetworkStatus sends a namespaced icon token through notify-send. D-Bus
    // delivers it as the notification image hint, so map it back to the same
    // Material glyphs used by the status bar.
    function iconGlyph(icon) {
        const icons = cfg.notifications.internetIcons ?? ({});
        const prefix = icons.iconTokenPrefix ?? "";
        if (!icon || !prefix)
            return "";
        const at = icon.indexOf(prefix);
        if (at < 0)
            return "";
        const key = icon.slice(at + prefix.length).split("?")[0];
        return icons[key] ?? "";
    }

    // The service stamps each wrapper when the notification arrives. Format once
    // at display time: the received time never changes, so no ticking timer.
    function receivedTimeString(notif) {
        if (!notif)
            return "";
        const ms = Number(notif.timestamp ?? notif.time ?? 0);
        if (!Number.isFinite(ms) || ms <= 0)
            return "";
        const when = new Date(ms);
        if (cfg.notifications.historyTime24Hour)
            return Qt.formatDateTime(when, "hh:mm");
        return Qt.formatDateTime(when, "hh:mm ap");
    }

    implicitHeight: layout.implicitHeight

    ColumnLayout {
        id: layout

        anchors.left: parent.left
        anchors.right: parent.right
        spacing: Appearance.space.compact

        RowLayout {
            Layout.fillWidth: true
            spacing: Appearance.space.compact + 2

            Rectangle {
                Layout.preferredWidth: root.avatarSize
                Layout.preferredHeight: root.avatarSize
                radius: width / 2
                color: root.statusGlyph.length > 0 || !root.notification?.image ? Qt.rgba(root.urgencyColor().r, root.urgencyColor().g, root.urgencyColor().b, Appearance.stateOpacity.focus) : "transparent"

                ClippingWrapperRectangle {
                    anchors.fill: parent
                    margin: 0
                    radius: width / 2
                    color: "transparent"
                    visible: notificationImage.status === Image.Ready

                    Image {
                        id: notificationImage

                        anchors.fill: parent
                        source: root.statusGlyph.length > 0 ? "" : (root.notification?.image ?? "")
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        cache: true
                        smooth: true
                    }
                }

                Image {
                    anchors.centerIn: parent
                    width: root.hasRealImage ? Math.min(cfg.notifications.iconSize, root.avatarSize) : cfg.notifications.glyphSize
                    height: width

                    source: root.statusGlyph.length > 0 ? "" : root.iconSource(root.notification?.appIcon ?? "")
                    fillMode: Image.PreserveAspectFit
                    visible: notificationImage.status !== Image.Ready && root.statusGlyph.length === 0
                }

                Text {
                    anchors.centerIn: parent

                    text: root.statusGlyph.length > 0 ? root.statusGlyph : "󰂚"
                    font.pixelSize: cfg.notifications.glyphSize
                    font.family: Appearance.materialIconFont
                    color: root.urgencyColor()
                    visible: notificationImage.status !== Image.Ready && (root.statusGlyph.length > 0 || !root.notification?.appIcon || root.notification.appIcon.length === 0)
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: cfg.notifications.cardSpacing

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Appearance.space.tiny

                    Text {
                        Layout.fillWidth: true
                        text: notification?.summary ?? "Notification"
                        color: surfaceContent
                        font.pixelSize: cfg.notifications.titleSize + 1
                        font.weight: Font.DemiBold
                        font.family: Appearance.fontFamily
                        elide: Text.ElideRight
                    }

                    Text {
                        id: receivedTimeText
                        text: root.receivedTimeString(notification)
                        color: surfaceVariantContent
                        font.pixelSize: cfg.notifications.historyTimestampSize
                        font.weight: Font.DemiBold
                        font.family: Appearance.fontFamily
                        visible: showTimestamp && text.length > 0
                    }
                }

                Text {
                    Layout.fillWidth: true
                    text: notification?.appName ?? ""
                    color: surfaceVariantContent
                    font.pixelSize: cfg.notifications.appNameSize - 2
                    font.family: Appearance.fontFamily
                    elide: Text.ElideRight
                    visible: text.length > 0
                }
            }
        }

        Text {
            visible: showBody && notification && notification.body.length > 0
            Layout.fillWidth: true
            text: notification.body
            wrapMode: Text.WordWrap
            maximumLineCount: root.bodyExpanded ? 200 : root.bodyMaxLines
            elide: root.bodyExpanded ? Text.ElideNone : Text.ElideRight
            color: surfaceVariantContent
            font.pixelSize: cfg.notifications.bodySize + 1
            font.family: Appearance.fontFamily
        }

        Flow {
            visible: showActions && notification && notification.actions.length > 0
            Layout.fillWidth: true
            spacing: Appearance.space.compact - 2

            Repeater {
                model: notification?.actions ?? []

                Rectangle {
                    required property var modelData

                    width: actionText.implicitWidth + 22
                    height: cfg.notifications.actionHeight
                    radius: cfg.notifications.actionRadius
                    color: Qt.rgba(root.primary.r, root.primary.g, root.primary.b, Appearance.stateOpacity.focus)

                    Text {
                        id: actionText

                        anchors.centerIn: parent
                        text: modelData.text
                        color: root.primary
                        font.pixelSize: cfg.notifications.actionFontSize
                        font.family: Appearance.fontFamily
                    }

                    MouseArea {
                        anchors.fill: parent

                        onClicked: ServiceNotifs.invokeAction(modelData.identifier, notification)
                    }
                }
            }
        }
    }
}
