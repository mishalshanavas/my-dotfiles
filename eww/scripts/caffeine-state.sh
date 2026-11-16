#!/usr/bin/env bash
caffeine_active() { [[ -e "${XDG_RUNTIME_DIR:?}/caffeine.active" ]]; }
