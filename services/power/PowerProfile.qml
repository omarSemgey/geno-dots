pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick
import "../.."

Singleton {
    id: root

    property string currentProfile: "Balanced"
    readonly property var profiles: ["Quiet", "Balanced", "Performance"]
    readonly property int currentProfileIndex: Math.max(0, profiles.indexOf(currentProfile))

    function setProfile(profile) {
        if (!profiles.includes(profile) || setProcess.running)
            return;
        setProcess.exec(["asusctl", "profile", "set", profile]);
    }

    function refresh() {
        if (!currentProcess.running)
            currentProcess.running = true;
    }

    Process {
        id: setProcess

        onExited: code => {
            if (code === 0)
                root.refresh();
            else
                console.warn("Power profile: asusctl failed to set the requested profile (exit " + code + ")");
        }
        stderr: StdioCollector {
            onStreamFinished: {
                if (text.trim().length > 0)
                    console.warn("Power profile:", text.trim());
            }
        }
    }

    Process {
        id: currentProcess

        command: ["asusctl", "profile", "get"]

        stdout: StdioCollector {
            onStreamFinished: {
                const output = text.trim();

                const match = output.match(/Active profile:\s*(\w+)/);

                if (match)
                    root.currentProfile = match[1];
            }
        }
    }

    Timer {
        interval: Config.services.polling.powerProfile
        running: true
        repeat: true

        onTriggered: root.refresh()
    }

    Component.onCompleted: refresh()
}
