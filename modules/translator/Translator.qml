import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

import "../.."

PanelWindow {
    id: root

    screen: ServiceScreens.focusedScreen

    property var colors: ServiceColors
    readonly property var cfg: Config
    readonly property var lcfg: cfg.omnibox
    readonly property var pcfg: Appearance.ui.popup
    readonly property int focusToken: ServiceTranslator.focusToken

    visible: ServiceTranslator.visible

    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    implicitWidth: lcfg.width
    // Fixed height: the card grows from the middle inside it, so the layer surface never resizes
    implicitHeight: 560

    anchors {
        top: true
        left: true
    }
    margins {
        top: Math.max(0, Math.round(((screen ? screen.height : 1080) - root.implicitHeight) / 2))
        left: Math.max(0, Math.round(((screen ? screen.width : 1920) - root.implicitWidth) / 2))
    }

    color: "transparent"

    mask: Region {
        item: root.visible ? card : null
    }

    property bool spelling: false
    property int selected: 0

    // The list belongs to the word still in the field
    readonly property bool fresh: ServiceTranslator.checkedWord !== "" && ServiceTranslator.checkedWord === search.text.trim()

    // A correctly spelled word shows as the only row
    readonly property var entries: ServiceTranslator.correct ? [ServiceTranslator.checkedWord] : ServiceTranslator.suggestions
    readonly property bool bodyOpen: root.spelling && ServiceTranslator.checkedWord !== ""

    readonly property real rowHeight: lcfg.itemHeight + 4
    readonly property int rows: Math.min(root.entries.length, 5)
    readonly property real bodyHeight: (root.rows > 0 ? root.rows * root.rowHeight + (root.rows - 1) * Appearance.space.compact : lcfg.itemHeight + 36) + Appearance.space.compact * 2

    function a(c, x) {
        return Qt.rgba(c.r, c.g, c.b, x);
    }

    function accept() {
        if (!root.spelling) {
            ServiceTranslator.translate(search.text);
            search.clear();
        } else if (root.fresh && root.entries.length > 0) {
            ServiceTranslator.copy(root.entries[root.selected]);
        } else {
            root.selected = 0;
            ServiceTranslator.spell(search.text);
        }
    }

    // aspell is local, so suggestions can follow the typing
    Timer {
        id: spellDelay
        interval: 150
        onTriggered: {
            if (ServiceTranslator.busy)
                restart();
            else
                ServiceTranslator.spell(search.text);
        }
    }

    function switchMode() {
        root.spelling = !root.spelling;
        root.selected = 0;
        ServiceTranslator.clearSpelling();
        if (root.spelling)
            spellDelay.restart();
        Qt.callLater(() => search.focusInput());
    }

    function move(step) {
        const count = root.entries.length;
        if (count > 0)
            root.selected = (root.selected + step + count) % count;
    }

    onVisibleChanged: {
        search.clear();
        root.spelling = false;
        root.selected = 0;
        ServiceTranslator.clearSpelling();
        if (visible)
            ServicePopupController.requestFocus("translator");
    }

    onFocusTokenChanged: if (visible && search)
        Qt.callLater(() => search.focusInput())

    ComponentPopupContainer {
        id: card

        width: parent.width
        height: 2 * contentMargin + header.implicitHeight + header.Layout.bottomMargin + contentSpacing + search.implicitHeight + (root.bodyOpen ? contentSpacing + root.pcfg.contentSeparatorHeight + root.pcfg.contentInnerSpacing + root.bodyHeight : 0)
        y: Math.round((root.height - height) / 2)

        Behavior on height {
            enabled: root.visible

            NumberAnimation {
                duration: ComponentMaterial3Anim.presets.standard.duration
                easing.type: ComponentMaterial3Anim.presets.standard.easing
            }
        }

        ComponentPopupHeader {
            id: header

            icon: root.spelling ? "󰓆" : "󰗊"
            title: root.spelling ? "Spelling" : "Translator"
            subtitle: {
                if (!root.spelling)
                    return "Type text and press Enter";
                if (ServiceTranslator.spellError)
                    return ServiceTranslator.spellError;
                if (ServiceTranslator.checkedWord === "")
                    return "Type a word";
                if (ServiceTranslator.correct)
                    return "Spelled correctly";
                return root.entries.length > 0 ? root.entries.length + " similar words" : "No results";
            }
        }

        ComponentPopupSearch {
            id: search

            icon: root.spelling ? "󰓆" : "󰗊"
            showRing: true
            placeholder: root.spelling ? "Spell it as best you can..." : "Enter text to translate..."

            onEscapePressed: ServiceTranslator.toggle()
            onAccepted: root.accept()
            onTextEdited: function (text) {
                if (!root.spelling)
                    return;
                root.selected = 0;
                if (text.trim())
                    spellDelay.restart();
                else
                    ServiceTranslator.clearSpelling();
            }
            onTabPressed: root.switchMode()
            onBacktabPressed: root.switchMode()
            Keys.onUpPressed: root.move(-1)
            Keys.onDownPressed: root.move(1)
        }

        ComponentPopupContent {
            opacity: root.bodyOpen ? 1 : 0
            visible: opacity > 0

            Behavior on opacity {
                NumberAnimation {
                    duration: ComponentMaterial3Anim.presets.standard.duration
                    easing.type: ComponentMaterial3Anim.presets.standard.easing
                }
            }

            ListView {
                id: list

                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.bottomMargin: Appearance.space.compact
                visible: root.entries.length > 0
                clip: true
                spacing: Appearance.space.compact
                boundsBehavior: Flickable.StopAtBounds
                model: root.entries
                currentIndex: root.selected
                onCurrentIndexChanged: if (currentIndex >= 0)
                    positionViewAtIndex(currentIndex, ListView.Contain)

                delegate: Rectangle {
                    id: row

                    required property string modelData
                    required property int index
                    readonly property bool selected: root.selected === index

                    width: list.width
                    height: root.rowHeight
                    radius: root.lcfg.itemRadius
                    color: selected ? root.a(root.colors.primary, Appearance.stateOpacity.selected) : root.colors.surfaceContainerHigh
                    border.width: Appearance.border.standard
                    border.color: selected ? root.a(root.colors.primary, Appearance.stateOpacity.selectedBorder) : root.a(root.colors.surfaceContent, Appearance.stateOpacity.hover)

                    Behavior on color {
                        ColorAnimation {
                            duration: ComponentMaterial3Anim.presets.quick.duration
                            easing.type: ComponentMaterial3Anim.presets.quick.easing
                        }
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: root.lcfg.padding - 2
                        spacing: root.lcfg.itemSpacing

                        Rectangle {
                            Layout.preferredWidth: root.lcfg.itemIconSize + 4
                            Layout.preferredHeight: root.lcfg.itemIconSize + 4
                            radius: root.lcfg.itemIconRadius + 6
                            color: root.a(root.colors.primary, Appearance.stateOpacity.focus)

                            Text {
                                anchors.centerIn: parent
                                text: ServiceTranslator.correct ? "󰄬" : "󰓆"
                                font.family: Appearance.materialIconFont
                                font.pixelSize: Appearance.font.title
                                color: root.colors.primary
                            }
                        }

                        Text {
                            Layout.fillWidth: true
                            text: row.modelData
                            font.family: Appearance.font.family
                            font.pixelSize: root.lcfg.itemTitleSize
                            font.weight: Font.Medium
                            color: root.colors.surfaceContent
                            elide: Text.ElideRight
                        }

                        Text {
                            visible: row.selected
                            text: "󰆏"
                            font.family: Appearance.materialIconFont
                            font.pixelSize: Appearance.font.huge
                            color: root.colors.primary
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        onPositionChanged: root.selected = row.index
                        onClicked: ServiceTranslator.copy(row.modelData)
                    }
                }
            }

            Text {
                Layout.fillWidth: true
                Layout.fillHeight: true
                visible: root.entries.length === 0
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                text: "No similar words found"
                font.family: Appearance.font.family
                font.pixelSize: root.lcfg.itemSubtitleSize
                color: root.colors.surfaceVariantContent
            }
        }
    }
}
