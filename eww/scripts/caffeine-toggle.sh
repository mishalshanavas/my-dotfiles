#!/usr/bin/env bash
set -euo pipefail
config_dir="${XDG_CONFIG_HOME:-$HOME/.config}"
source "$config_dir/eww/scripts/caffeine-state.sh"
exec 9>"${XDG_RUNTIME_DIR:?}/eww-caffeine.lock"
flock -w 5 9 || exit 1
if caffeine_active; then
 systemctl --user stop eww-caffeine.service
else
 systemctl --user start eww-caffeine.service || { notify-send Caffeine 'Could not enable Caffeine' || true; exit 1; }
fi
