#!/usr/bin/env bash
set -uo pipefail

[[ "${SERVICE_RESULT:-success}" == success ]] || exit 0

for _ in {1..8}; do
    windows=$(eww --no-daemonize active-windows 2>/dev/null) || exit 0
    layers=$(niri msg -j layers) || exit 1
    if jq -e 'any(.[]; .namespace == "gtk-layer-shell" and .layer == "Top")' <<< "$layers" >/dev/null; then
        exit 0
    fi

    if niri msg -j outputs | jq -e 'any(.[]; .logical != null)' >/dev/null; then
        # Eww can retain the window ID after Niri loses its layer surface.
        if grep -Fxq 'primary: bar' <<< "$windows"; then
            eww --no-daemonize close primary || exit 1
        fi
        eww --no-daemonize open --id primary bar && exit 0
    fi
    sleep 0.25
done

exit 1
