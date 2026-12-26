import QtQuick 6.10
import QtQuick.Layouts 6.10
import "../.."

RowLayout {
    id: root

    property var colors: ServiceColors
    readonly property var cfg: Config

    property string icon: ""
    property string title: ""
    property string subtitle: ""
    property string trailing: ""

    Layout.fillWidth: true
    Layout.bottomMargin: 2
    spacing: cfg.spacing.medium

    Rectangle {
        visible: root.icon.length > 0
        Layout.preferredWidth: 40
        Layout.preferredHeight: 40
        radius: cfg.rounding.medium
        color: Qt.rgba(colors.primary.r, colors.primary.g, colors.primary.b, cfg.stateOpacity.accentContainer)

        Text {
            anchors.centerIn: parent
            text: root.icon
            font.family: cfg.appearance.materialIconFont
            font.pixelSize: 22
            color: colors.primary
        }
    }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 0

        Text {
            Layout.fillWidth: true
            text: root.title
            font.family: cfg.fontFamily
            font.pixelSize: cfg.typography.mediumTitle.size
            font.weight: Font.DemiBold
            color: colors.surfaceContent
            elide: Text.ElideRight
        }

        Text {
            visible: root.subtitle.length > 0
            Layout.fillWidth: true
            text: root.subtitle
            font.family: cfg.fontFamily
            font.pixelSize: cfg.typography.bodySmall.size
            color: Qt.rgba(colors.surfaceVariantContent.r, colors.surfaceVariantContent.g, colors.surfaceVariantContent.b, cfg.stateOpacity.muted)
            elide: Text.ElideRight
        }
    }

    Text {
        visible: root.trailing.length > 0
        text: root.trailing
        font.family: cfg.fontFamily
        font.pixelSize: cfg.typography.bodySmall.size
        color: Qt.rgba(colors.surfaceVariantContent.r, colors.surfaceVariantContent.g, colors.surfaceVariantContent.b, cfg.stateOpacity.muted)
    }
}
