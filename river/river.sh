#!/bin/sh

# please don't flashbang me
brightnessctl set 40%

# start dbus if needed
[ -z "$DBUS_SESSION_BUS_ADDRESS" ] && eval $(dbus-launch --sh-syntax)

# start pipewire
# export runtime dir if missing
export XDG_RUNTIME_DIR="/tmp/xdg-runtime-$(id -u)"
mkdir -p "$XDG_RUNTIME_DIR"
chmod 700 "$XDG_RUNTIME_DIR"

pipewire &
pipewire-pulse &
wireplumber &

export XDG_SESSION_TYPE=wayland
export XDG_CURRENT_DESKTOP=river

rm /tmp/river-autostart.lock
exec dbus-run-session river -c $HOME/.config/river/init
