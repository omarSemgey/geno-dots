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
        if (!profiles.includes(profile))
            return;
        ServiceExternalApps.run(["asusctl", "profile", "set", profile], "power-profile");

        currentProfile = profile;
    }

    function refresh() {
        if (!currentProcess.running)
            currentProcess.running = true;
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
