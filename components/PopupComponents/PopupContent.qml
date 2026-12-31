import QtQuick 6.10
import QtQuick.Layouts 6.10
import "../.."

ColumnLayout {
    id: root

    property var colors: ServiceColors
    readonly property var cfg: Config
    property bool showDivider: true

    readonly property color divider: Qt.rgba(colors.surfaceContent.r, colors.surfaceContent.g, colors.surfaceContent.b, Appearance.stateOpacity.hover)

    default property alias content: root.data

    Layout.fillWidth: true
    Layout.fillHeight: true

    spacing: Appearance.ui.popup.contentInnerSpacing

    // A line that fades out at both ends
    Rectangle {
        visible: root.showDivider

        Layout.fillWidth: true
        Layout.preferredHeight: Appearance.ui.popup.contentSeparatorHeight

        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop {
                position: 0.0
                color: Qt.rgba(colors.surfaceContent.r, colors.surfaceContent.g, colors.surfaceContent.b, 0.0)
            }
            GradientStop {
                position: 0.5
                color: root.divider
            }
            GradientStop {
                position: 1.0
                color: Qt.rgba(colors.surfaceContent.r, colors.surfaceContent.g, colors.surfaceContent.b, 0.0)
            }
        }
    }
}
