pragma Singleton

import QtQuick 6.10
import Quickshell
import Quickshell.Io
import "../.."

Singleton {
    id: root

    property bool isRecording: false
    property string lastRecordingPath: ""
    property string recordingsDir: Config.paths.recordingsDir

    property bool startPending: false
    property string focusedMonitor: ""
    property string audioSource: ""

    readonly property bool clipboardCopyEnabled: Config.screenRecorder.copyToClipboard

    Component.onCompleted: {
        mkdirProc.running = true;
        dbusListener.running = true;
    }

    onRecordingsDirChanged: mkdirProc.exec(["mkdir", "-p", root.recordingsDir])

    function toggleRecording() {
        if (isRecording)
            stopRecording();
        else
            startRecording();
    }

    function startRecording() {
        if (isRecording || startPending)
            return;
        startPending = true;
        focusedMonitor = "";
        audioSource = "";

        const timestamp = new Date().toISOString().replace(/[:.]/g, '-').slice(0, 19);

        const filename = `recording-${timestamp}.mp4`;
        const filepath = `${recordingsDir}/${filename}`;

        root.lastRecordingPath = filepath;

        monitorProc.exec(["sh", "-c", "hyprctl monitors -j | jq -r '.[] | select(.focused == true) | .name'"]);
    }

    function stopRecording() {
        if (!isRecording || !recordProc.running)
            return;
        recordProc.signal(2);
    }

    function startWhenReady() {
        if (!startPending || focusedMonitor === "" || audioSource === "")
            return;
        startPending = false;
        recordProc.exec(["wf-recorder", "-o", focusedMonitor, "-F", `scale=${Math.max(160, 2 * Math.round(Config.screenRecorder.width / 2))}:-2`, "-f", root.lastRecordingPath, "-c", "libx264", "-p", `crf=${Math.max(0, Math.min(51, Config.screenRecorder.crf))}`, "-p", `preset=${Config.screenRecorder.preset}`, "--audio=" + audioSource]);
    }

    // Offer the finished file itself on the clipboard, not just its path.
    function copyRecordingToClipboard(path) {
        if (!path || !root.clipboardCopyEnabled || copyProc.running)
            return;
        const uriScript = "import pathlib,sys; sys.stdout.write(pathlib.Path(sys.argv[1]).as_uri()+'\\r\\n')";
        copyProc.exec(["sh", "-c", "test -s \"$1\" || exit 0; python3 -c " + ServiceExternalApps.shellQuote(uriScript) + " \"$1\" | wl-copy -t text/uri-list", "sh", path]);
    }

    Process {
        id: mkdirProc

        command: ["mkdir", "-p", root.recordingsDir]
    }

    Process {
        id: monitorProc

        stdout: StdioCollector {
            onStreamFinished: {
                const monitor = this.text.trim();

                if (!monitor) {
                    console.warn("ScreenRecorder: no focused monitor found");
                    root.startPending = false;
                    return;
                }

                root.focusedMonitor = monitor;
                if (!sourceProc.running)
                    sourceProc.running = true;
            }
        }

        stderr: StdioCollector {
            onStreamFinished: {
                if (this.text.trim())
                    console.warn("ScreenRecorder monitor error: " + this.text.trim());
            }
        }
    }

    Process {
        id: sourceProc

        command: ["pactl", "get-default-sink"]

        stdout: StdioCollector {
            onStreamFinished: {
                const sink = this.text.trim();

                if (!sink) {
                    console.warn("ScreenRecorder: no default sink found");
                    root.startPending = false;
                    return;
                }

                root.audioSource = sink + ".monitor";
                root.startWhenReady();
            }
        }

        stderr: StdioCollector {
            onStreamFinished: {
                if (this.text.trim())
                    console.warn("ScreenRecorder audio source error: " + this.text.trim());
            }
        }

        onExited: function (exitCode, exitStatus) {
            if (exitCode !== 0)
                root.startPending = false;
        }
    }

    Process {
        id: recordProc

        stdout: SplitParser {}

        stderr: StdioCollector {
            onStreamFinished: {
                if (this.text.trim())
                    console.warn("ScreenRecorder wf-recorder: " + this.text.trim());
            }
        }

        onStarted: root.isRecording = true

        onExited: function (exitCode, exitStatus) {
            root.isRecording = false;
            root.startPending = false;
            if (exitCode !== 0)
                console.warn("ScreenRecorder: wf-recorder exited with " + exitCode);
            else
                root.copyRecordingToClipboard(root.lastRecordingPath);
        }
    }

    Process {
        id: copyProc

        onExited: function (exitCode) {
            if (exitCode !== 0)
                console.warn("ScreenRecorder: failed to copy recording to clipboard");
        }
    }

    Process {
        id: dbusListener

        command: ["stdbuf", "-oL", "dbus-monitor", "--session", "type='signal',interface='org.quickshell.ScreenRecorder',member='Toggle'"]

        stdout: SplitParser {
            onRead: data => {
                if (data.includes("member=Toggle"))
                    root.toggleRecording();
            }
        }
        onExited: dbusRetry.restart()
    }

    Timer {
        id: dbusRetry
        interval: Config.services.polling.notifications
        repeat: false
        onTriggered: dbusListener.running = true
    }
}
