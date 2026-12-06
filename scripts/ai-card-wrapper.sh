#!/bin/bash
# Wrapper to set up Hyprland/Wayland environment for ai-card

# Find Hyprland instance signature
if [[ -z "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]]; then
    for f in "$XDG_RUNTIME_DIR"/hypr/*; do
        if [[ -S "$f/.socket.sock" ]]; then
            export HYPRLAND_INSTANCE_SIGNATURE=$(basename "$f")
            break
        fi
    done
fi

# Ensure Wayland display is set
if [[ -z "${WAYLAND_DISPLAY:-}" ]]; then
    export WAYLAND_DISPLAY="wayland-1"
fi

# Ensure XDG_RUNTIME_DIR is set
export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"

# Launch qs
exec qs -c ai-card