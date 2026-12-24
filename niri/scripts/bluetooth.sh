#!/usr/bin/env bash
# Bluetooth menu, launched by Mod+Shift+B (see niri/src/binds.kdl).
# Depends on: bluetoothctl, tofi, wpctl (WirePlumber), notify-send.
# One menu in, one bluetoothctl action out. No config, no daemon.
# Cancelling any menu exits 0 quietly.

SCAN_SECONDS=10

# Show device lines ("Device <MAC> <name...>") on stdin in tofi and print
# the chosen MAC. Display lines carry the MAC in parens so the choice maps
# back unambiguously even with duplicate or space-containing names.
# Returns 1 on cancel, 2 when the list was empty.
pick_device() {
    local prompt="$1"
    local -a macs=() displays=()
    local line mac name display choice i
    while IFS= read -r line; do
        mac="${line#Device }"
        mac="${mac%% *}"
        name="${line#Device "$mac"}"
        name="${name# }"
        [ -n "$name" ] || name="$mac"
        if [ "$name" = "$mac" ]; then
            display="$mac"
        else
            display="$name ($mac)"
        fi
        macs+=("$mac")
        displays+=("$display")
    done
    [ "${#macs[@]}" -gt 0 ] || return 2
    choice=$(printf '%s\n' "${displays[@]}" | tofi --prompt-text "$prompt") || return 1
    [ -n "$choice" ] || return 1
    for i in "${!displays[@]}"; do
        if [ "${displays[$i]}" = "$choice" ]; then
            printf '%s\n' "${macs[$i]}"
            return 0
        fi
    done
    return 1
}

# Known devices: paired plus anything discovered this session, deduped by MAC.
all_devices() {
    { bluetoothctl devices Paired; bluetoothctl devices; } 2>/dev/null |
        awk '!seen[$2]++'
}

# Power on and run a time-bounded scan so discovery cannot hang forever.
scan() {
    bluetoothctl power on >/dev/null 2>&1
    timeout "$SCAN_SECONDS" bluetoothctl scan on >/dev/null 2>&1 || true
    bluetoothctl scan off >/dev/null 2>&1
}

# Point the default sink/source at the just-connected BT device, matching
# WirePlumber nodes by bluez name (e.g. bluez_output.AA_BB_CC_DD_EE_FF.1).
# Retries briefly while the audio nodes appear after connecting.
switch_audio() {
    local mac_us="${1//:/_}"
    local attempt id info found
    for attempt in 1 2 3 4 5; do
        found=0
        for id in $(wpctl status 2>/dev/null |
            grep -E '^ *│ +(\* +)?[0-9]+\.' | grep -oE '[0-9]+'); do
            info=$(wpctl inspect "$id" 2>/dev/null) || continue
            grep -qi "bluez.*$mac_us" <<<"$info" || continue
            if grep -q 'media.class = "Audio/Sink"' <<<"$info"; then
                wpctl set-default "$id"
                found=1
            elif grep -q 'media.class = "Audio/Source"' <<<"$info"; then
                wpctl set-default "$id"
                found=1
            fi
        done
        [ "$found" = 1 ] && return 0
        [ "$attempt" = 5 ] || sleep 1
    done
    notify-send "Bluetooth" "No matching audio device for $1"
    return 0
}

# connect <MAC>: connect, then switch the audio default to it.
connect() {
    local out
    out=$(bluetoothctl connect "$1" 2>&1)
    if printf '%s' "$out" | grep -qi successful; then
        notify-send "Bluetooth" "Connected to $1"
        switch_audio "$1"
    else
        notify-send "Bluetooth" "Failed to connect to $1"
        return 1
    fi
}

action=$(printf 'Connect\nPair\nDisconnect\nRemove\n' |
    tofi --prompt-text 'Bluetooth: ') || exit 0
[ -n "$action" ] || exit 0

case "$action" in
    Connect)
        scan
        mac=$(all_devices | pick_device 'Connect: ')
        rc=$?
        [ "$rc" = 0 ] || { [ "$rc" = 2 ] && notify-send "Bluetooth" "No devices found"; exit 0; }
        connect "$mac"
        ;;
    Pair)
        scan
        mac=$(all_devices | pick_device 'Pair: ')
        rc=$?
        [ "$rc" = 0 ] || { [ "$rc" = 2 ] && notify-send "Bluetooth" "No devices found"; exit 0; }
        bluetoothctl pair "$mac" >/dev/null 2>&1
        bluetoothctl trust "$mac" >/dev/null 2>&1
        connect "$mac"
        ;;
    Disconnect)
        mac=$(bluetoothctl devices Connected 2>/dev/null | pick_device 'Disconnect: ')
        rc=$?
        [ "$rc" = 0 ] || { [ "$rc" = 2 ] && notify-send "Bluetooth" "No connected devices"; exit 0; }
        bluetoothctl disconnect "$mac" >/dev/null 2>&1
        notify-send "Bluetooth" "Disconnected $mac"
        ;;
    Remove)
        mac=$(bluetoothctl devices Paired 2>/dev/null | pick_device 'Remove: ')
        rc=$?
        [ "$rc" = 0 ] || { [ "$rc" = 2 ] && notify-send "Bluetooth" "No paired devices"; exit 0; }
        bluetoothctl remove "$mac" >/dev/null 2>&1
        notify-send "Bluetooth" "Removed $mac"
        ;;
esac
