#!/usr/bin/env bash
set -euo pipefail
flag="${XDG_RUNTIME_DIR:?}/caffeine.active"
trap 'rm -f "$flag"' EXIT
trap 'exit 0' TERM INT
touch "$flag"
systemd-notify --ready
while :; do sleep 3600 & wait $!; done
