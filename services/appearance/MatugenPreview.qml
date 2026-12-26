pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property string imagePath: ""
    property int currentIndex: 0
    property var palettes: []
    property bool visible: false

    readonly property int paletteCount: 4
    readonly property string outputDir: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/quickshell/assets/matugenPreview"

    signal updated

    function palettePath(index) {
        return root.outputDir + "/index" + index + ".json";
    }

    function toggle() {
        root.visible = !root.visible;
    }

    IpcHandler {
        target: "matugenPreview"

        function toggle(): void {
            root.toggle();
        }
    }

    function generate(path) {
        root.imagePath = path;
        root.palettes = [null, null, null, null];
        root.currentIndex = 0;
        root.runMatugen();
    }

    function runMatugen() {
        if (root.currentIndex >= root.paletteCount) {
            root.savePalettes();
            root.toggle();
            root.updated();
            return;
        }

        generateProcess.command = ["matugen", "image", root.imagePath, "--dry-run", "--source-color-index", root.currentIndex, "--json", "hex"];
        generateProcess.running = true;
    }

    function savePalettes() {
        const writers = [writer0, writer1, writer2, writer3];
        for (let i = 0; i < root.paletteCount; i++)
            writers[i].setText(JSON.stringify(root.palettes[i] ?? ({}), null, 2));
    }

    // Persistent writers: no synchronous Qt.createQmlObject while previewing.
    FileView {
        id: writer0
        path: root.palettePath(0)
    }
    FileView {
        id: writer1
        path: root.palettePath(1)
    }
    FileView {
        id: writer2
        path: root.palettePath(2)
    }
    FileView {
        id: writer3
        path: root.palettePath(3)
    }

    Process {
        id: ensureDir
        command: ["mkdir", "-p", root.outputDir]
    }

    Component.onCompleted: ensureDir.exec(["mkdir", "-p", root.outputDir])

    Process {
        id: generateProcess

        property string output: ""

        stdout: SplitParser {
            onRead: data => {
                generateProcess.output += data;
            }
        }

        onExited: {
            try {
                const json = JSON.parse(generateProcess.output);
                const newPalettes = root.palettes.slice();
                newPalettes[root.currentIndex] = json;
                root.palettes = newPalettes;
                generateProcess.output = "";
                root.currentIndex++;
                root.runMatugen();
            } catch (e) {
                console.warn("matugen parse error:", e);
            }
        }
    }
}
