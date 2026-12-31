import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../.."

Item {
    id: root

    property var colors: ServiceColors
    readonly property var cfg: Config
    readonly property var pcfg: Appearance.ui.popup

    property alias text: input.text

    property string icon: "\uDB80\uDF49"

    property string placeholder: "Search..."

    property int iconSize: pcfg.searchIconSize

    property real fieldOpacity: pcfg.searchFieldOpacity

    // Something small on the right, like a result count (empty: nothing)
    property string trailing: ""

    // The ring outside the field while it has the focus: off where the window is exactly as big as the field
    property bool showRing: true

    // Programmatic resets must not write back into the shared popup state;
    // doing so made the focus-token binding re-enter while a popup opened.
    property bool suppressTextEdited: false

    signal accepted
    signal escapePressed
    signal textEdited(string text)
    signal tabPressed
    signal backtabPressed
    signal pastePressed

    Layout.fillWidth: true
    implicitHeight: pcfg.searchHeight

    function a(c, x) {
        return Qt.rgba(c.r, c.g, c.b, x);
    }

    function focusInput() {
        input.forceActiveFocus();
    }

    function clear() {
        suppressTextEdited = true;
        input.clear();
        suppressTextEdited = false;
    }

    // A soft ring around the field while it has the focus
    Rectangle {
        anchors.fill: field
        anchors.margins: root.pcfg.searchFocusRingMargin
        radius: field.radius - root.pcfg.searchFocusRingMargin
        color: "transparent"
        border.width: root.pcfg.searchFocusRingWidth
        border.color: root.a(colors.primary, root.showRing && input.activeFocus ? 0.16 : 0)
        Behavior on border.color {
            ColorAnimation {
                duration: ComponentMaterial3Anim.presets.standard.duration
                easing.type: ComponentMaterial3Anim.presets.standard.easing
            }
        }
    }

    Rectangle {
        id: field
        anchors.fill: parent

        radius: root.pcfg.searchRadius

        color: root.a(colors.surfaceContainerHighest, root.fieldOpacity)

        border.width: Appearance.border.standard
        border.color: input.activeFocus ? root.a(colors.primary, Appearance.stateOpacity.muted) : root.a(colors.outlineVariant, Appearance.stateOpacity.borderFocus)
        Behavior on border.color {
            ColorAnimation {
                duration: ComponentMaterial3Anim.presets.standard.duration
                easing.type: ComponentMaterial3Anim.presets.standard.easing
            }
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Appearance.ui.popup.searchLeftMargin
            anchors.rightMargin: Appearance.ui.popup.searchRightMargin

            spacing: Appearance.space.normal

            Rectangle {
                Layout.preferredWidth: root.pcfg.searchIconBox
                Layout.preferredHeight: root.pcfg.searchIconBox

                radius: root.pcfg.searchIconBoxRadius

                color: root.a(colors.primary, input.activeFocus ? 0.24 : 0.14)
                Behavior on color {
                    ColorAnimation {
                        duration: ComponentMaterial3Anim.presets.standard.duration
                        easing.type: ComponentMaterial3Anim.presets.standard.easing
                    }
                }

                Text {
                    anchors.centerIn: parent

                    text: root.icon

                    font.family: Appearance.materialIconFont
                    font.pixelSize: root.iconSize

                    color: colors.primary
                }
            }

            TextField {
                id: input

                focus: true

                Layout.fillWidth: true

                color: colors.surfaceContent

                font.family: Appearance.font.family
                font.pixelSize: root.pcfg.searchInputFontSize

                placeholderText: root.placeholder

                placeholderTextColor: root.a(colors.surfaceVariantContent, Appearance.stateOpacity.soft)

                selectionColor: root.a(colors.primary, Appearance.stateOpacity.occupied)
                selectedTextColor: colors.surfaceContent

                background: Item {}

                selectByMouse: true

                onTextChanged: if (!root.suppressTextEdited)
                    root.textEdited(text)

                Keys.onReturnPressed: function (event) {
                    root.accepted();
                    event.accepted = true;
                }

                Keys.onEnterPressed: function (event) {
                    root.accepted();
                    event.accepted = true;
                }

                Keys.onEscapePressed: function (event) {
                    root.escapePressed();
                    event.accepted = true;
                }

                Keys.onTabPressed: function (event) {
                    root.tabPressed();
                    event.accepted = true;
                }

                // Shift+Tab is Key_Backtab in Qt Quick, not Tab with a modifier.
                Keys.onBacktabPressed: function (event) {
                    root.backtabPressed();
                    event.accepted = true;
                }

                // Let normal text pasting continue, but tell the owner so a
                // clipboard image can be intercepted for reverse search.
                Keys.onPressed: function (event) {
                    if ((event.modifiers & Qt.ControlModifier) !== 0 && event.key === Qt.Key_V)
                        root.pastePressed();
                }
            }

            Text {
                visible: root.trailing !== ""
                text: root.trailing
                font.family: Appearance.font.family
                font.pixelSize: root.pcfg.searchCountFontSize
                color: colors.surfaceVariantContent
            }
        }
    }
}
