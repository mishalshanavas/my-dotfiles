#!/usr/bin/env bash
set -euo pipefail
config_dir="${XDG_CONFIG_HOME:-$HOME/.config}"
fail() { notify-send "Suspend cancelled" "$1" 2>/dev/null || true; exit 1; }
if [[ "${1:-}" == power-key ]]; then
 state=$("$config_dir/eww/scripts/power-toggle.sh" status) || fail "Cannot determine Anti Jual state"
 case "$state" in off) exit 0;; on) ;; *) fail "Unknown Anti Jual state";; esac
fi
exec 9>"${XDG_RUNTIME_DIR:?}/niri-suspend.lock"
flock -n 9 || exit 0
"$config_dir/swaylock/lock.sh" || fail "Screen lock failed; the laptop was left awake"
output=$(systemctl --no-ask-password suspend 2>&1) || fail "$output"
