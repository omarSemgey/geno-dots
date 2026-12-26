import QtQuick 6.10
import QtQuick.Layouts 6.10

import ".."

// Inline QR result card: a header (type tile + headline), an optional warning,
// the details, and the one primary action that Enter also triggers. It sizes
// itself from its content (the omnibox window reads `naturalHeight`), never
// exceeds the omnibox's own height, and scrolls only past that.
Item {
    id: root

    property var colors: ServiceColors
    readonly property var cfg: Config
    readonly property var lcfg: cfg.omnibox
    readonly property var so: cfg.stateOpacity

    property var view: ({})
    property real maxHeight: lcfg.height

    signal activated

    readonly property string kind: root.view?.kind ?? "text"
    readonly property string typeLabel: root.view?.type ?? ""
    readonly property string headline: root.view?.headline ?? ""
    readonly property string warning: root.view?.warning ?? ""
    readonly property string feedback: root.view?.feedback ?? ""
    readonly property bool busy: root.view?.busy ?? false
    readonly property string primary: root.view?.primary ?? ""
    readonly property var allFields: root.view?.fields ?? []

    // Short facts become rows; the long one (URL, raw text) gets its own block.
    // A row that only repeats the headline is dropped.
    readonly property var rows: root.allFields.filter(f => !f.long && String(f.value).toLowerCase() !== root.headline.toLowerCase())
    readonly property var longField: root.allFields.find(f => f.long) ?? null
    readonly property bool failed: /fail|missing/i.test(root.feedback)

    readonly property var typeGlyphs: ({
            url: "󰌹",
            wifi: "󰖩",
            otp: "󰌋",
            email: "󰇰",
            geo: "󰟙",
            contact: "󰀓",
            event: "󰃭",
            uri: "󰌷",
            text: "󰧭"
        })
    readonly property var actionGlyphs: ({
            Open: "󰏌",
            Connect: "󰖩",
            Copy: "󰆏",
            Done: "󰄬"
        })

    readonly property real pad: 2
    readonly property real naturalHeight: contentColumn.implicitHeight + root.pad * 2

    property real reveal: 1

    function a(c, x) {
        return Qt.rgba(c.r, c.g, c.b, x);
    }

    onVisibleChanged: if (visible)
        revealAnim.restart()

    NumberAnimation {
        id: revealAnim

        target: root
        property: "reveal"
        from: 0
        to: 1
        duration: ComponentMaterial3Anim.duration.standard
        easing.type: ComponentMaterial3Anim.easing.standard
    }

    height: Math.min(root.maxHeight, root.naturalHeight)

    Item {
        anchors.fill: parent
        clip: true

        ComponentStyledFlickable {
            id: flick

            anchors.fill: parent
            showScrollBar: root.naturalHeight > root.height
            contentWidth: width
            contentHeight: root.naturalHeight

            Column {
                id: contentColumn

                x: 0
                y: root.pad
                width: flick.width
                spacing: root.cfg.spacing.medium

                opacity: root.reveal
                transform: Translate {
                    y: (1 - root.reveal) * 8
                }

                // ---- header: what it is, and its name
                RowLayout {
                    width: parent.width
                    spacing: root.lcfg.itemSpacing + 2

                    Rectangle {
                        Layout.preferredWidth: 48
                        Layout.preferredHeight: 48
                        Layout.alignment: Qt.AlignVCenter

                        radius: 15
                        color: root.a(root.colors.primary, root.so.tile)

                        Text {
                            anchors.centerIn: parent

                            text: root.typeGlyphs[root.kind] ?? "󰐲"
                            font.family: root.cfg.appearance.materialIconFont
                            font.pixelSize: root.cfg.font.title + 2
                            color: root.colors.primary
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        spacing: root.lcfg.microSpacing

                        Text {
                            Layout.fillWidth: true
                            visible: root.typeLabel.length > 0 && root.typeLabel !== root.headline

                            text: root.typeLabel
                            font.family: root.cfg.font.family
                            font.pixelSize: root.lcfg.itemSubtitleSize
                            color: root.colors.surfaceVariantContent
                            elide: Text.ElideRight
                        }

                        Text {
                            Layout.fillWidth: true

                            text: root.headline
                            font.family: root.cfg.font.family
                            font.pixelSize: root.lcfg.itemTitleSize + 5
                            font.weight: Font.DemiBold
                            fontSizeMode: Text.HorizontalFit
                            minimumPixelSize: root.lcfg.itemTitleSize
                            color: root.colors.surfaceContent
                            elide: Text.ElideRight
                        }
                    }
                }

                // ---- warning: only when there is something to be careful about
                Rectangle {
                    visible: root.warning.length > 0
                    width: parent.width
                    height: warningRow.implicitHeight + 20

                    radius: 12
                    color: root.a(root.colors.errorContainer, 0.35)
                    border.width: root.cfg.ui.popup.borderWidth
                    border.color: root.a(root.colors.error, root.so.accentBorder)

                    RowLayout {
                        id: warningRow

                        x: 12
                        y: 10
                        width: parent.width - 24
                        spacing: 10

                        Text {
                            Layout.alignment: Qt.AlignTop

                            text: "󰀪"
                            font.family: root.cfg.appearance.materialIconFont
                            font.pixelSize: root.cfg.font.xl
                            color: root.colors.error
                        }

                        Text {
                            Layout.fillWidth: true

                            text: root.warning
                            font.family: root.cfg.font.family
                            font.pixelSize: root.lcfg.itemSubtitleSize + 1
                            color: root.colors.surfaceContent
                            wrapMode: Text.Wrap
                        }
                    }
                }

                // ---- details
                Rectangle {
                    visible: root.rows.length > 0 || root.longField !== null
                    width: parent.width
                    height: wellColumn.implicitHeight + 12

                    radius: root.lcfg.itemRadius - 4
                    color: root.a(root.colors.surfaceContainerLow, 0.8)
                    border.width: root.cfg.ui.popup.borderWidth
                    border.color: root.a(root.colors.surfaceContent, root.so.whisper)

                    Column {
                        id: wellColumn

                        x: 14
                        y: 6
                        width: parent.width - 28

                        Text {
                            visible: root.longField !== null
                            width: parent.width
                            topPadding: 8
                            bottomPadding: 8

                            text: root.longField ? root.longField.value : ""
                            font.family: root.cfg.font.family
                            font.pixelSize: root.lcfg.itemSubtitleSize + 1
                            lineHeight: 1.2
                            color: root.longField && root.kind === "url" ? root.colors.surfaceVariantContent : root.colors.surfaceContent
                            wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                            maximumLineCount: root.kind === "url" ? 3 : 5
                            elide: Text.ElideRight
                        }

                        Repeater {
                            model: root.rows

                            Item {
                                id: row

                                required property var modelData
                                required property int index

                                width: wellColumn.width
                                height: rowLayout.implicitHeight + 18

                                Rectangle {
                                    visible: row.index > 0 || root.longField !== null

                                    width: parent.width
                                    height: 1
                                    color: root.a(root.colors.surfaceContent, root.so.divider)
                                }

                                RowLayout {
                                    id: rowLayout

                                    y: 9
                                    width: parent.width
                                    spacing: root.lcfg.itemSpacing

                                    Text {
                                        Layout.preferredWidth: 92
                                        Layout.alignment: Qt.AlignTop

                                        text: row.modelData.label
                                        font.family: root.cfg.font.family
                                        font.pixelSize: root.lcfg.itemSubtitleSize
                                        color: root.colors.surfaceVariantContent
                                        elide: Text.ElideRight
                                    }

                                    Text {
                                        Layout.fillWidth: true

                                        text: row.modelData.value
                                        font.family: root.cfg.font.family
                                        font.pixelSize: root.lcfg.itemSubtitleSize + 1
                                        color: root.colors.surfaceContent
                                        wrapMode: Text.Wrap
                                        maximumLineCount: 2
                                        elide: Text.ElideRight
                                    }
                                }
                            }
                        }
                    }
                }

                // ---- progress / outcome of the action (Wi-Fi connect)
                RowLayout {
                    visible: root.feedback.length > 0
                    width: parent.width
                    spacing: 8

                    Text {
                        text: root.failed ? "󰀪" : root.busy ? "󰖩" : "󰄬"
                        font.family: root.cfg.appearance.materialIconFont
                        font.pixelSize: root.cfg.font.large
                        color: root.failed ? root.colors.error : root.colors.primary
                    }

                    Text {
                        Layout.fillWidth: true

                        text: root.feedback
                        font.family: root.cfg.font.family
                        font.pixelSize: root.lcfg.itemSubtitleSize + 1
                        color: root.failed ? root.colors.error : root.colors.primary
                        wrapMode: Text.Wrap
                    }
                }

                // ---- the one action; Enter does the same
                Rectangle {
                    id: action

                    width: parent.width
                    height: 46

                    radius: 15
                    color: root.colors.primary
                    opacity: root.busy ? root.so.muted : 1

                    Behavior on opacity {
                        NumberAnimation {
                            duration: ComponentMaterial3Anim.duration.fast
                        }
                    }

                    Rectangle {
                        anchors.fill: parent

                        radius: parent.radius
                        color: root.colors.primaryContent
                        opacity: actionArea.pressed ? root.so.pressed : actionArea.containsMouse && !root.busy ? root.so.hover : 0

                        Behavior on opacity {
                            NumberAnimation {
                                duration: ComponentMaterial3Anim.duration.fast
                            }
                        }
                    }

                    Row {
                        anchors.centerIn: parent
                        spacing: 8

                        Text {
                            anchors.verticalCenter: parent.verticalCenter

                            text: root.actionGlyphs[root.primary] ?? "󰆏"
                            font.family: root.cfg.appearance.materialIconFont
                            font.pixelSize: root.cfg.font.xl + 2
                            color: root.colors.primaryContent
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter

                            text: root.busy ? "Connecting…" : root.primary
                            font.family: root.cfg.font.family
                            font.pixelSize: root.cfg.font.large
                            font.weight: Font.DemiBold
                            color: root.colors.primaryContent
                        }
                    }

                    // the same keycap the calculator card uses, tuned for a filled button
                    Rectangle {
                        anchors.right: parent.right
                        anchors.rightMargin: 12
                        anchors.verticalCenter: parent.verticalCenter

                        width: 26
                        height: 24
                        radius: 7
                        color: "transparent"
                        border.width: 1
                        border.color: root.a(root.colors.primaryContent, 0.35)
                        visible: !root.busy

                        Text {
                            anchors.centerIn: parent

                            text: "󰌑"
                            font.family: root.cfg.appearance.materialIconFont
                            font.pixelSize: root.lcfg.itemSubtitleSize + 2
                            color: root.a(root.colors.primaryContent, 0.8)
                        }
                    }

                    MouseArea {
                        id: actionArea

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: root.busy ? Qt.ArrowCursor : Qt.PointingHandCursor

                        onClicked: if (!root.busy)
                            root.activated()
                    }
                }
            }
        }
    }
}
