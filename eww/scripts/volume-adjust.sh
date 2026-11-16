#!/usr/bin/env bash
set -euo pipefail
exec 9>"${XDG_RUNTIME_DIR:?}/volume-adjust.lock"
flock -w 3 9
case "${1:-}" in
 mute) exec pactl set-sink-mute @DEFAULT_SINK@ toggle ;;
 up) delta=5 ;;
 down) delta=-5 ;;
 *) exit 2 ;;
esac
current=$(LC_ALL=C pactl get-sink-volume @DEFAULT_SINK@ | awk 'NR==1 {gsub(/%/, "", $5); print $5}')
[[ "$current" =~ ^[0-9]+$ ]] || exit 1
target=$((current + delta))
((target < 0)) && target=0
((target > 100)) && target=100
pactl set-sink-volume @DEFAULT_SINK@ "${target}%"
