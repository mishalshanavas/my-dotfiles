#!/usr/bin/env bash
# Adjust backlight brightness for the Eww bar. Never goes below 10%.

set -euo pipefail
exec 9>"${XDG_RUNTIME_DIR:?}/brightness-adjust.lock"
flock -w 3 9 || exit 1
direction=${1:-}
min_pct=10
step_pct=${2:-10}
[[ "$step_pct" =~ ^[1-9][0-9]?$ ]] || exit 2

if ! command -v brightnessctl >/dev/null 2>&1; then
    notify-send "Brightness" "brightnessctl not found" 2>/dev/null || true
    exit 1
fi

current=$(brightnessctl -c backlight get 2>/dev/null) || exit 1
max=$(brightnessctl -c backlight max 2>/dev/null) || exit 1

case "$current:$max" in
    *[!0-9:]*|:|*:|:*) exit 1 ;;
esac

((max > 0)) || exit 1
min=$(( (max * min_pct + 99) / 100 ))
step=$(( (max * step_pct + 99) / 100 ))

case "$direction" in
    up)
        target=$(( current + step ))
        [ "$target" -gt "$max" ] && target=$max
        ;;
    down)
        target=$(( current - step ))
        [ "$target" -lt "$min" ] && target=$min
        ;;
    *)
        exit 0
        ;;
esac

brightnessctl -c backlight set "$target" >/dev/null 2>&1
