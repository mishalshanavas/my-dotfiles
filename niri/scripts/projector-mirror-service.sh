#!/usr/bin/env bash
# Mirror the laptop panel to the HDMI display whenever it is connected.

set -uo pipefail

source_output="${NIRI_MIRROR_SOURCE:-eDP-1}"
target_output="${NIRI_MIRROR_TARGET:-HDMI-A-1}"
mirror_pid=""

while true; do
    if [[ -n "$mirror_pid" ]] && ! kill -0 "$mirror_pid" 2>/dev/null; then
        wait "$mirror_pid" || true
        mirror_pid=""
    fi

    if niri msg --json outputs 2>/dev/null | jq -e \
        --arg source "$source_output" --arg target "$target_output" \
        '.[$source].logical != null and .[$target].logical != null' >/dev/null; then
        if [[ -z "$mirror_pid" ]]; then
            wl-mirror --fullscreen-output "$target_output" --backend screencopy-shm "$source_output" &
            mirror_pid=$!
        fi
    elif [[ -n "$mirror_pid" ]]; then
        # Close the mirror before it can linger on the laptop after HDMI is unplugged.
        kill "$mirror_pid" 2>/dev/null || true
        wait "$mirror_pid" || true
        mirror_pid=""
    fi

    sleep 2
done
