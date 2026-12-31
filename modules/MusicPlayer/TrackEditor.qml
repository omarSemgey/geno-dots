pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import "../.."

ColumnLayout {
    id: root
    property string path
    property color accent
    property string error: ""
    property string extension: ""
    property var values: ({})
    signal done

    spacing: Appearance.space.normal

    function save() {
        if (tool.running)
            return;
        const tags = Object.assign({}, values);
        const added = newKey.text.trim().toLowerCase();
        if (added)
            tags[added] = newValue.text;
        error = "";
        tool.command = ["music-tool", "save", path, JSON.stringify({ name: nameField.text, tags: tags })];
        tool.saving = true;
        tool.running = true;
    }

    Component.onCompleted: {
        tool.command = ["music-tool", "read", path];
        tool.running = true;
    }

    Process {
        id: tool
        property bool saving: false
        stdout: StdioCollector {
            onStreamFinished: {
                let reply;
                try {
                    reply = JSON.parse(text);
                } catch (e) {
                    root.error = "music-tool did not answer. Is it installed?";
                    return;
                }
                if (reply.error) {
                    root.error = reply.error;
                    return;
                }
                if (tool.saving) {
                    ServiceMusic.fileSaved(root.path, reply.path);
                    root.done();
                    return;
                }
                nameField.text = reply.name;
                root.extension = reply.ext;
                root.values = reply.tags;
                tagList.model = Object.keys(reply.tags);
                nameField.forceActiveFocus();
            }
        }
    }

    Text {
        text: "Edit tags"
        color: Appearance.palette.cream
        font.family: Appearance.ui.musicPlayer.bodyFont
        font.weight: Font.Medium
        font.pixelSize: Appearance.font.title
    }
    RowLayout {
        Text {
            Layout.preferredWidth: 110
            text: "filename"
            color: Appearance.palette.cream
            opacity: Appearance.stateOpacity.muted
            font.family: Appearance.ui.musicPlayer.bodyFont
        }
        MusicField {
            id: nameField
            Layout.fillWidth: true
            accent: root.accent
            onAccepted: root.save()
        }
        Text {
            text: root.extension
            color: Appearance.palette.cream
            opacity: Appearance.stateOpacity.muted
            font.family: Appearance.ui.musicPlayer.bodyFont
        }
    }
    ListView {
        id: tagList
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        spacing: Appearance.space.tight
        boundsBehavior: Flickable.StopAtBounds
        // Keeps every field alive so Tab and typed text survive scrolling.
        cacheBuffer: 4000

        delegate: RowLayout {
            id: row
            required property string modelData
            width: tagList.width
            Text {
                Layout.preferredWidth: 110
                elide: Text.ElideRight
                text: row.modelData
                color: Appearance.palette.cream
                opacity: Appearance.stateOpacity.muted
                font.family: Appearance.ui.musicPlayer.bodyFont
            }
            MusicField {
                Layout.fillWidth: true
                accent: root.accent
                text: root.values[row.modelData] ?? ""
                onTextEdited: root.values[row.modelData] = text
                onAccepted: root.save()
            }
        }
    }
    RowLayout {
        MusicField {
            id: newKey
            Layout.preferredWidth: 150
            accent: root.accent
            placeholderText: "new tag"
        }
        MusicField {
            id: newValue
            Layout.fillWidth: true
            accent: root.accent
            placeholderText: "value"
            onAccepted: root.save()
        }
    }
    RowLayout {
        Text {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: root.error
            color: ServiceColors.error
            font.family: Appearance.ui.musicPlayer.bodyFont
        }
        MusicButton {
            label: "Cancel"
            onClicked: root.done()
        }
        MusicButton {
            label: "Save"
            primary: true
            accent: root.accent
            onClicked: root.save()
        }
    }
}
