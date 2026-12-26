#!/usr/bin/env bash
# KDE Connect bridge for the shell. ServiceKdeConnect is the only caller.
#
#   kdeconnect.sh state            print the daemon state and every device's raw D-Bus properties
#   kdeconnect.sh accept <id>      accept a pairing request from the device
#   kdeconnect.sh reject <id>      decline a pairing request (or cancel our own)
#   kdeconnect.sh browse <id>      mount the device with sshfs and open it in the file manager
#
# Everything goes through busctl (systemd), so there is no jq / qdbus / python dependency.
# Missing plugin objects (battery of an unreachable phone, a disabled plugin) simply print
# nothing, and the service treats that as "not available".

BUS=org.kde.kdeconnect
ROOT=/modules/kdeconnect

bus() {
    busctl --user "$@"
}

props() {
    bus --json=short call "$BUS" "$1" org.freedesktop.DBus.Properties GetAll s "$2" 2>/dev/null
}

state() {
    local ids id path
    if ! ids=$(bus call "$BUS" "$ROOT" org.kde.kdeconnect.daemon devices bb false false 2>/dev/null); then
        echo DOWN
        return 0
    fi
    echo UP
    for id in $(grep -oE '"[^"]+"' <<<"$ids" | tr -d '"'); do
        path=$ROOT/devices/$id
        printf 'DEV\t%s\t%s\n' "$id" "$(props "$path" org.kde.kdeconnect.device)"
        printf 'BAT\t%s\t%s\n' "$id" "$(props "$path/battery" org.kde.kdeconnect.device.battery)"
        printf 'NET\t%s\t%s\n' "$id" "$(props "$path/connectivity_report" org.kde.kdeconnect.device.connectivity_report)"
    done
}

accept() {
    bus call "$BUS" "$ROOT/devices/$1" org.kde.kdeconnect.device acceptPairing >/dev/null 2>&1
}

reject() {
    local path=$ROOT/devices/$1
    bus call "$BUS" "$path" org.kde.kdeconnect.device cancelPairing >/dev/null 2>&1 || bus call "$BUS" "$path" org.kde.kdeconnect.device rejectPairing >/dev/null 2>&1
}

browse() {
    local out
    out=$(bus call "$BUS" "$ROOT/devices/$1/sftp" org.kde.kdeconnect.device.sftp startBrowsing 2>/dev/null) || return 1
    [[ $out == *true* ]]
}

case "$1" in
state) state ;;
accept) accept "$2" ;;
reject) reject "$2" ;;
browse) browse "$2" ;;
*)
    echo "usage: ${0##*/} state|accept|reject|browse [device-id]" >&2
    exit 2
    ;;
esac
