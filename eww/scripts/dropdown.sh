#!/usr/bin/env bash
set -u
if [ "${1:-}" = key ]; then
 [ "${2:-}" = Escape ] || exit 0
 set -- close
fi
case "${1:-}" in volume|brightness|network|bluetooth|power|close) ;; *) exit 2;; esac
active=$(eww active-windows)
for item in volume brightness network bluetooth power; do
 eww close "dropdown-$item" >/dev/null 2>&1 || true
done
eww update control_open=false
[ "$1" = close ] && exit 0
if printf '%s\n' "$active" | grep -q "^dropdown-$1:"; then exit 0; fi
eww update control_open=true
eww open "dropdown-$1"
