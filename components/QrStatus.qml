import QtQuick 6.10
import QtQuick.Layouts 6.10

import ".."

// What the QR mode shows while there is no result: waiting for an image,
// reading one, or telling you why the last one didn't work. It replaces the
// old single list row, so the field's hint and a row no longer say the same
// thing twice. Clicking it is the same as pressing Enter.
Item {
    id: root

    property var colors: ServiceColors
    readonly property var cfg: Config
    readonly property var lcfg: cfg.omnibox
    readonly property var so: Appearance.stateOpacity

    property string status: "idle" // idle | scanning | none | error
    property string message: ""

    signal activated

    readonly property bool scanning: root.status === "scanning"
    readonly property bool failed: root.status === "none" || root.status === "error"

    readonly property string title: {
        if (root.scanning)
            return "Reading image…";
        if (root.failed)
            return root.message.length > 0 ? root.message : "Couldn’t scan QR code";
        return "Scan a QR code";
    }
    readonly property string detail: {
        if (root.scanning)
            return "Looking for a QR code";
        if (!root.failed)
            return "Copy an image of the code, then paste it here";
        if (/no image/i.test(root.message))
            return "Copy a picture of the code first";
        if (/no qr/i.test(root.message))
            return "Try a sharper or larger image";
        if (/missing/i.test(root.message))
            return "zbarimg isn’t installed";
        return "Copy the image again and retry";
    }

    function a(c, x) {
        return Qt.rgba(c.r, c.g, c.b, x);
    }

    // one small keycap, in the style of the calculator card's hint
    component KeyCap: Rectangle {
        id: cap

        property string label: ""
        property string glyph: ""

        implicitHeight: 24
        implicitWidth: Math.max(26, capRow.implicitWidth + 16)

        radius: Appearance.shape.keycap
        color: "transparent"
        border.width: Appearance.border.standard
        border.color: root.a(root.colors.surfaceContent, root.so.border)

        Row {
            id: capRow

            anchors.centerIn: parent
            spacing: Appearance.space.tiny
            Text {
                visible: cap.glyph.length > 0
                anchors.verticalCenter: parent.verticalCenter

                text: cap.glyph
                font.family: Appearance.materialIconFont
                font.pixelSize: root.lcfg.itemSubtitleSize + 2
                color: root.colors.surfaceVariantContent
            }

            Text {
                visible: cap.label.length > 0
                anchors.verticalCenter: parent.verticalCenter

                text: cap.label
                font.family: Appearance.font.family
                font.pixelSize: root.lcfg.itemSubtitleSize
                color: root.colors.surfaceVariantContent
            }
        }
    }

    ColumnLayout {
        anchors.centerIn: parent
        width: parent.width - Appearance.ui.popup.contentMargin * 2
        spacing: Appearance.space.compact

        Rectangle {
            id: tile

            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: 64
            Layout.preferredHeight: 64
            Layout.bottomMargin: 4

            radius: 20
            clip: true
            color: root.failed ? root.a(root.colors.errorContainer, 0.45) : root.a(root.colors.primary, root.so.tile)

            Behavior on color {
                ColorAnimation {
                    duration: ComponentMaterial3Anim.presets.standard.duration
                    easing.type: ComponentMaterial3Anim.presets.standard.easing
                }
            }

            Text {
                anchors.centerIn: parent

                text: root.failed ? "󰗖" : "󰐳"
                font.family: Appearance.materialIconFont
                font.pixelSize: Appearance.font.display + 4
                color: root.failed ? root.colors.error : root.colors.primary
            }

            // a single scan line while the image is being read
            Rectangle {
                id: scanLine

                visible: root.scanning
                x: 10
                width: tile.width - 20
                height: 2
                radius: 1
                color: root.colors.primary
                y: 10

                SequentialAnimation on y {
                    running: ComponentMaterial3Anim.enabled && root.scanning && root.visible
                    loops: Animation.Infinite

                    NumberAnimation {
                        from: 10
                        to: tile.height - 12
                        duration: ComponentMaterial3Anim.presets.continuous.duration * 0.7
                        easing.type: ComponentMaterial3Anim.presets.continuous.easing
                    }
                    NumberAnimation {
                        from: tile.height - 12
                        to: 10
                        duration: ComponentMaterial3Anim.presets.continuous.duration * 0.7
                        easing.type: ComponentMaterial3Anim.presets.continuous.easing
                    }
                }
            }
        }

        Text {
            Layout.fillWidth: true

            horizontalAlignment: Text.AlignHCenter
            text: root.title
            font.family: Appearance.font.family
            font.pixelSize: root.lcfg.itemTitleSize + 1
            font.weight: Font.Medium
            color: root.colors.surfaceContent
            elide: Text.ElideRight
        }

        Text {
            Layout.fillWidth: true

            horizontalAlignment: Text.AlignHCenter
            text: root.detail
            font.family: Appearance.font.family
            font.pixelSize: root.lcfg.itemSubtitleSize
            color: root.colors.surfaceVariantContent
            wrapMode: Text.Wrap
        }

        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 8
            opacity: root.scanning ? 0 : 1
            spacing: Appearance.space.compact
            Behavior on opacity {
                NumberAnimation {
                    duration: ComponentMaterial3Anim.presets.quick.duration
                    easing.type: ComponentMaterial3Anim.presets.quick.easing
                }
            }

            KeyCap {
                visible: !root.failed
                label: "Ctrl V"
            }

            Text {
                visible: !root.failed

                text: "or"
                font.family: Appearance.font.family
                font.pixelSize: root.lcfg.itemSubtitleSize
                color: root.colors.surfaceVariantContent
            }

            KeyCap {
                glyph: "󰌑"
            }

            Text {
                visible: root.failed

                text: "to try again"
                font.family: Appearance.font.family
                font.pixelSize: root.lcfg.itemSubtitleSize
                color: root.colors.surfaceVariantContent
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: root.scanning ? Qt.ArrowCursor : Qt.PointingHandCursor

        onClicked: if (!root.scanning)
            root.activated()
    }
}
