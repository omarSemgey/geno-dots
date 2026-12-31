import QtQuick 6.10
import QtQuick.Layouts 6.10
import "../.."

RowLayout {
    id: root

    property var colors: ServiceColors
    readonly property var cfg: Config
    readonly property var pcfg: Appearance.ui.popup

    property string icon: ""
    property string title: ""
    property string subtitle: ""
    property string trailing: ""

    Layout.fillWidth: true
    Layout.bottomMargin: Appearance.space.micro
    spacing: Appearance.space.normal

    Rectangle {
        visible: root.icon.length > 0
        Layout.preferredWidth: root.pcfg.headerIconBox
        Layout.preferredHeight: root.pcfg.headerIconBox
        radius: Appearance.shape.rounded
        color: Qt.rgba(colors.primary.r, colors.primary.g, colors.primary.b, Appearance.stateOpacity.accentContainer)

        Text {
            anchors.centerIn: parent
            text: root.icon
            font.family: Appearance.materialIconFont
            font.pixelSize: Appearance.font.title
            color: colors.primary
        }
    }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 0

        Text {
            Layout.fillWidth: true
            text: root.title
            font.family: Appearance.fontFamily
            font.pixelSize: Appearance.typography.mediumTitle.size
            font.weight: Font.DemiBold
            color: colors.surfaceContent
            elide: Text.ElideRight
        }

        Text {
            visible: root.subtitle.length > 0
            Layout.fillWidth: true
            text: root.subtitle
            font.family: Appearance.fontFamily
            font.pixelSize: Appearance.typography.bodySmall.size
            color: Qt.rgba(colors.surfaceVariantContent.r, colors.surfaceVariantContent.g, colors.surfaceVariantContent.b, Appearance.stateOpacity.muted)
            elide: Text.ElideRight
        }
    }

    Text {
        visible: root.trailing.length > 0
        text: root.trailing
        font.family: Appearance.fontFamily
        font.pixelSize: Appearance.typography.bodySmall.size
        color: Qt.rgba(colors.surfaceVariantContent.r, colors.surfaceVariantContent.g, colors.surfaceVariantContent.b, Appearance.stateOpacity.muted)
    }
}
