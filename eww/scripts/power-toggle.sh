#!/usr/bin/env bash
set -euo pipefail
runtime=${XDG_RUNTIME_DIR:?}
exec 9>"$runtime/power-block.lock"
flock -w 3 9 || exit 1
wanted="$runtime/anti-jual.enabled"
case "${1:-}" in
 status)
  if [[ -e "$wanted" ]]; then echo off; else
   state=$(systemctl --user show anti-jual.service -p ActiveState --value) || exit 1
   case "$state" in inactive|failed) echo on;; active|activating|deactivating) echo off;; *) exit 1;; esac
  fi;;
 toggle)
  if [[ -e "$wanted" ]]; then
   systemctl --user stop anti-jual.service
   rm -f "$wanted"
   notify-send 'Anti Jual Mode' 'Off — power button suspends' || true
  else
   touch "$wanted"
   if ! systemctl --user start anti-jual.service; then
    notify-send 'Anti Jual Mode' 'Power button blocked in Niri; system inhibitor failed' || true
    exit 1
   fi
   notify-send 'Anti Jual Mode' 'On — physical power button disabled' || true
  fi;;
 *) echo 'Usage: power-toggle.sh {status|toggle}' >&2; exit 2;;
esac
