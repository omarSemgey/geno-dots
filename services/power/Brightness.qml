pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

import "../.."

// Each configured backlight gets its own watched FileView. If only one
// backlight exists, screens without their own mapping use it; otherwise an
// unmapped screen stays unavailable instead of sharing another monitor's value.
Singleton {
    id: root

    property real brightness: 0.5
    property real maxBrightness: 1.0

    readonly property real level: brightness
    readonly property int percentage: percentageForDevice(root.targetDevice)

    property string fallbackDevice: ""
    property string targetDevice: ""
    property string targetScreenName: ""
    property var deviceState: ({})
    property bool brightnessFileReady: false

    property int currentValue: 0
    property int maxValue: 0

    readonly property var devices: {
        const map = Config.paths.monitorBacklights ?? ({});
        const list = [];
        for (const screen of Object.keys(map)) {
            const device = map[screen] ? String(map[screen]) : "";
            if (device !== "" && !list.includes(device))
                list.push(device);
        }
        if (list.length === 0 && root.fallbackDevice !== "")
            list.push(root.fallbackDevice);
        return list;
    }

    readonly property string backlightPath: root.targetDevice !== "" ? root.cfg.paths.backlightRoot + "/" + root.targetDevice + "/brightness" : ""
    readonly property string maxBrightnessPath: root.targetDevice !== "" ? root.cfg.paths.backlightRoot + "/" + root.targetDevice + "/max_brightness" : ""

    readonly property var cfg: Config
    readonly property int brightnessStep: Math.max(1, Math.min(100, root.cfg.osd.brightnessStep))

    Component.onCompleted: {
        const map = Config.paths.monitorBacklights ?? ({});
        const keys = Object.keys(map);
        if (keys.length > 0)
            root.setTargetDevice(String(map[keys[0]]));
        else
            detectProc.running = true;
    }

    // The configured backlights can load after startup, so retarget when the list changes.
    onDevicesChanged: {
        const configured = Object.keys(Config.paths.monitorBacklights ?? ({})).length > 0;
        if (configured && root.devices.length > 0 && !root.devices.includes(root.targetDevice))
            root.setTargetDevice(root.devices[0]);
    }

    function deviceForScreen(name) {
        const map = Config.paths.monitorBacklights ?? ({});
        if (name && map[name])
            return String(map[name]);
        const configured = Object.keys(map).filter(key => !!map[key]).map(key => String(map[key]));
        if (configured.length === 1)
            return configured[0];
        if (configured.length === 0)
            return root.fallbackDevice !== "" ? root.fallbackDevice : root.targetDevice;
        return "";
    }

    function availableForScreen(name) {
        return root.deviceForScreen(name) !== "";
    }

    function stateForDevice(device) {
        return root.deviceState[device] ?? ({});
    }

    function percentageForDevice(device) {
        const state = root.stateForDevice(device);
        return state.maxValue > 0 ? Math.round(state.currentValue / state.maxValue * 100) : 0;
    }

    function percentageForScreen(name) {
        return root.percentageForDevice(root.deviceForScreen(name));
    }

    function setTargetScreen(name) {
        root.targetScreenName = String(name ?? "");
        const device = root.deviceForScreen(root.targetScreenName);
        if (device !== "")
            root.setTargetDevice(device);
    }

    function setTargetDevice(device) {
        if (!device || device === root.targetDevice)
            return;
        root.targetDevice = device;
        root.syncTarget();
    }

    function syncTarget() {
        const state = root.stateForDevice(root.targetDevice);
        root.currentValue = state.currentValue ?? 0;
        root.maxValue = state.maxValue ?? 0;
        root.brightness = root.maxValue > 0 ? root.currentValue / root.maxValue : 0;
        const controller = root.controllerForDevice(root.targetDevice);
        root.brightnessFileReady = controller ? controller.ready : false;
    }

    function updateState(device, current, max) {
        if (!device)
            return;
        const next = Object.assign({}, root.deviceState);
        const previous = next[device] ?? ({});
        const currentValue = current !== undefined ? current : (previous.currentValue ?? 0);
        const maxValue = max !== undefined ? max : (previous.maxValue ?? 0);
        next[device] = {
            currentValue: currentValue,
            maxValue: maxValue
        };
        root.deviceState = next;
        if (device === root.targetDevice)
            root.syncTarget();
    }

    function controllerForDevice(device) {
        for (let i = 0; i < backlightViews.count; i++) {
            const controller = backlightViews.objectAt(i);
            if (controller && controller.device === device)
                return controller;
        }
        return null;
    }

    function runSetForDevice(device, target) {
        if (!device)
            return;
        const controller = root.controllerForDevice(device);
        if (controller)
            controller.set(target);
    }

    function increaseForScreen(name) {
        root.runSetForDevice(root.deviceForScreen(name), `${root.brightnessStep}%+`);
    }

    function decreaseForScreen(name) {
        root.runSetForDevice(root.deviceForScreen(name), `${root.brightnessStep}%-`);
    }

    function toggleLowestForScreen(name) {
        const device = root.deviceForScreen(name);
        root.runSetForDevice(device, root.percentageForDevice(device) <= 2 ? "100%" : "1%");
    }

    function increaseBrightness() {
        root.runSetForDevice(root.targetDevice, `${root.brightnessStep}%+`);
    }
    function decreaseBrightness() {
        root.runSetForDevice(root.targetDevice, `${root.brightnessStep}%-`);
    }
    function toggleLowestBrightness() {
        root.toggleLowestForScreen(root.targetDevice);
    }

    Instantiator {
        id: backlightViews

        model: root.devices

        delegate: Item {
            id: controller

            property string device: String(root.devices[index] ?? "")
            property string brightnessPath: root.cfg.paths.backlightRoot + "/" + controller.device + "/brightness"
            property string maxPath: root.cfg.paths.backlightRoot + "/" + controller.device + "/max_brightness"
            property bool ready: false

            Component.onCompleted: maxProc.exec(["cat", controller.maxPath])

            function applyBrightness(raw) {
                const value = parseInt(String(raw).trim(), 10);
                if (isNaN(value))
                    return;
                controller.ready = true;
                root.updateState(controller.device, value, undefined);
            }

            function set(target) {
                if (controller.device === "" || setProc.running)
                    return;
                setProc.exec(["brightnessctl", "-d", controller.device, "set", target]);
            }

            FileView {
                path: controller.brightnessPath
                watchChanges: true

                onLoaded: controller.applyBrightness(text())
                onFileChanged: reload()
            }

            Process {
                id: maxProc

                stdout: StdioCollector {
                    onStreamFinished: {
                        const value = parseInt(text.trim(), 10);
                        if (!isNaN(value) && value > 0)
                            root.updateState(controller.device, undefined, value);
                    }
                }
            }

            Process {
                id: setProc
            }
        }
    }

    Process {
        id: detectProc

        command: ["find", root.cfg.paths.backlightRoot, "-mindepth", "1", "-maxdepth", "1", "-printf", "%f\n"]

        stdout: StdioCollector {
            onStreamFinished: {
                const device = text.trim();
                if (device.length === 0)
                    return;
                root.fallbackDevice = device;
                if (Object.keys(Config.paths.monitorBacklights ?? ({})).length === 0)
                    root.setTargetDevice(device);
            }
        }
    }
}
