#!/usr/bin/env bash
set -euo pipefail
rm -f "${XDG_RUNTIME_DIR:?}/caffeine.active"
# Also reset skipped idle timeouts after a direct stop or unexpected failure.
if systemctl --user is-active --quiet niri.service; then
 systemctl --user --no-block try-restart niri-swayidle.service
fi
