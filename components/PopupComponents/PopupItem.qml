import QtQuick
import QtQuick.Layouts
import "../.."

// One row of a ComponentPopupList: an icon tile, a title and a subtitle. The selection itself is drawn by the list.
Item {
    id: root

    property var colors: ServiceColors
    readonly property var cfg: Config
    readonly property var pcfg: Appearance.ui.popup

    property bool selected: false

    property string title: ""
    property string subtitle: ""

    // What goes in the tile: a glyph of the icon font, a (big) text like an emoji, or an image like an app icon
    property string glyph: ""
    property string emoji: ""
    property url image: ""

    // A glyph on the right, shown while the row is selected
    property string trailing: ""

    // Replaces the title and subtitle (the clipboard shows images)
    property Component preview: null

    property real rowHeight: pcfg.itemHeight

    signal clicked
    signal hovered

    function a(c, x) {
        return Qt.rgba(c.r, c.g, c.b, x);
    }

    width: ListView.view ? ListView.view.width : Appearance.ui.popup.itemFallbackWidth
    height: rowHeight

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: root.pcfg.itemMarginH
        anchors.rightMargin: root.pcfg.itemMarginH
        anchors.topMargin: root.pcfg.itemMarginV
        anchors.bottomMargin: root.pcfg.itemMarginV
        spacing: root.pcfg.itemSpacing

        Rectangle {
            Layout.preferredWidth: root.pcfg.itemIconBox
            Layout.preferredHeight: root.pcfg.itemIconBox
            Layout.alignment: Qt.AlignVCenter

            radius: root.pcfg.itemIconRadius
            color: root.a(colors.primary, root.selected ? 0.24 : 0.10)
            Behavior on color {
                ColorAnimation {
                    duration: ComponentMaterial3Anim.presets.micro.duration
                    easing.type: ComponentMaterial3Anim.presets.micro.easing
                }
            }

            Image {
                id: icon
                anchors.centerIn: parent
                width: root.pcfg.itemIconImageSize
                height: root.pcfg.itemIconImageSize
                visible: root.image.toString() !== ""
                source: root.image
                fillMode: Image.PreserveAspectFit
            }

            Text {
                anchors.centerIn: parent
                visible: !icon.visible && root.emoji === ""
                text: root.glyph
                font.family: Appearance.materialIconFont
                font.pixelSize: Appearance.typography.titleLarge.size
                color: colors.primary
            }

            Text {
                anchors.centerIn: parent
                visible: root.emoji !== ""
                text: root.emoji
                font.pixelSize: Appearance.typography.glyphLarge.size
                color: colors.surfaceContent
            }
        }

        Loader {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: root.preview !== null
            sourceComponent: root.preview
        }

        ColumnLayout {
            visible: root.preview === null
            Layout.fillWidth: true
            spacing: root.pcfg.itemSubtitleSpacing

            Text {
                Layout.fillWidth: true
                text: root.title
                font.family: Appearance.font.family
                font.pixelSize: root.pcfg.itemTitleSize
                font.weight: Font.Medium
                color: colors.surfaceContent
                elide: Text.ElideRight
            }

            Text {
                Layout.fillWidth: true
                visible: root.subtitle !== ""
                text: root.subtitle
                font.family: Appearance.font.family
                font.pixelSize: root.pcfg.itemSubtitleSize
                color: root.a(colors.surfaceVariantContent, Appearance.stateOpacity.borderFocus)
                elide: Text.ElideRight
            }
        }

        Text {
            visible: root.selected && root.trailing !== ""
            text: root.trailing
            font.family: Appearance.materialIconFont
            font.pixelSize: root.pcfg.itemTrailingIconSize
            color: colors.primary
        }
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        onPositionChanged: root.hovered()
        onClicked: root.clicked()
    }
}
