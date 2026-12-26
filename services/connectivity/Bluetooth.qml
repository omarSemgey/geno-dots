pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Bluetooth as Bt

import "../.."

// Owns every Bluetooth derivation and write. Panels only render the lists and
// forward clicks to these named actions.
Singleton {
    id: root

    readonly property var adapter: Bt.Bluetooth.defaultAdapter
    readonly property var devices: Bt.Bluetooth.devices

    readonly property var connectedDevices: Bt.Bluetooth.devices.values.filter(d => d.connected)
    readonly property bool hasConnection: connectedDevices.length > 0
    readonly property int deviceCount: connectedDevices.length
    readonly property string deviceName: hasConnection ? (connectedDevices[0]?.name ?? "Device") : ""

    readonly property var sortedDevices: [...Bt.Bluetooth.devices.values].sort((a, b) => {
        if (a.connected !== b.connected)
            return b.connected - a.connected;
        if (a.bonded !== b.bonded)
            return b.bonded - a.bonded;
        return a.name.localeCompare(b.name);
    })

    readonly property bool isEnabled: adapter?.enabled ?? false
    readonly property bool discovering: adapter?.discovering ?? false

    function setEnabled(enabled: bool) {
        if (!adapter)
            return;
        adapter.enabled = !!enabled;
    }

    function toggleEnabled() {
        root.setEnabled(!root.isEnabled);
    }

    function setDiscovering(discovering: bool) {
        if (!adapter)
            return;
        adapter.discovering = !!discovering;
    }

    function toggleDiscovery() {
        root.setDiscovering(!root.discovering);
    }

    function connect(device) {
        if (device)
            device.connected = true;
    }

    function disconnect(device) {
        if (device)
            device.connected = false;
    }

    function statusOf(device) {
        if (!device)
            return "Available";
        if (device.state === Bt.BluetoothDeviceState.Connecting)
            return "Connecting...";
        if (device.connected)
            return "Connected";
        if (device.bonded)
            return "Paired";
        return "Available";
    }

    function openSettings() {
        ServiceExternalApps.openBluetoothSettings();
    }
}
