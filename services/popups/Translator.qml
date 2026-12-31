pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "../.."

Singleton {
    id: root

    signal translationReceived(string text)

    property string translation: ""
    property var request: null

    readonly property bool visible: ServiceShellState.isOpen("translator")
    readonly property int focusToken: ServicePopupController.token("translator")

    function show() {
        ServiceShellState.show("translator");
        ServicePopupController.reset("translator");
        ServicePopupController.requestFocus("translator");
    }

    function close() {
        ServiceShellState.close("translator");
        ServicePopupController.reset("translator");
    }

    function toggle() {
        if (root.visible)
            root.close();
        else
            root.show();
    }

    // Called on Enter: the request is made here and ServiceOsd shows the result.
    function translate(text) {
        root.close();
        const query = String(text ?? "").trim();
        if (!query)
            return false;

        const target = /[\u0600-\u06FF]/.test(query) ? Config.translator.arabicTarget : Config.translator.defaultTarget;
        const xhr = new XMLHttpRequest();
        root.cancel();
        root.request = xhr;
        xhr.onreadystatechange = () => {
            if (xhr.readyState !== XMLHttpRequest.DONE || xhr !== root.request)
                return;
            timeout.stop();
            root.request = null;
            let result = "";
            try {
                if (xhr.status === 200) {
                    const first = JSON.parse(xhr.responseText)[0];
                    result = Array.isArray(first) ? first[0] : first;
                }
            } catch (error) {
                console.warn("Translator:", error);
            }
            root.publish(result || "Translation failed.");
        };
        xhr.open("GET", "https://clients5.google.com/translate_a/t?client=dict-chrome-ex&sl=auto&tl=" + target + "&q=" + encodeURIComponent(query));
        root.publish("Translating…");
        timeout.restart();
        xhr.send();
        return true;
    }

    function publish(text) {
        root.translation = text;
        root.translationReceived(text);
    }

    function cancel() {
        const pending = root.request;
        root.request = null;
        if (pending)
            pending.abort();
    }

    Timer {
        id: timeout
        interval: 8000
        onTriggered: {
            root.cancel();
            root.publish("Translation failed.");
        }
    }

    // Spelling mode: offline suggestions from aspell
    property var suggestions: []
    property string checkedWord: ""
    property bool correct: false
    property bool checking: false
    property string spellError: ""
    readonly property alias busy: speller.running

    function spell(word) {
        const query = String(word ?? "").trim();
        if (!query || speller.running)
            return;
        root.checking = true;
        speller.word = query;
        speller.running = true;
    }

    function clearSpelling() {
        root.suggestions = [];
        root.checkedWord = "";
        root.correct = false;
        root.spellError = "";
    }

    function copy(word) {
        Quickshell.execDetached(["wl-copy", "--", word]);
        root.close();
    }

    Process {
        id: speller

        property string word: ""

        command: ["sh", "-c", "printf '^%s\\n' \"$1\" | aspell -a -d en_US --sug-mode=bad-spellers", "spell", word]

        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.split("\n").slice(1).filter(line => line !== "");
                const miss = lines.find(line => line.startsWith("&"));
                root.suggestions = miss ? miss.slice(miss.indexOf(": ") + 2).split(", ").slice(0, 20) : [];
                root.correct = lines.length > 0 && lines.every(line => /^[*+-]/.test(line));
                root.spellError = text === "" ? "aspell did not run" : "";
                root.checkedWord = speller.word;
                root.checking = false;
            }
        }
    }

    IpcHandler {
        target: "translator"

        function toggle() {
            root.toggle();
        }

        function translate(text: string) {
            root.translate(text);
        }
    }
}
