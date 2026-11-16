#!/usr/bin/env bash
choice=$(printf 'Brighter\nDimmer\n' | fuzzel --dmenu --prompt='Brightness > ')
case "$choice" in Brighter) action=up;; Dimmer) action=down;; *) exit 0;; esac
exec "$HOME/.config/eww/scripts/brightness-adjust.sh" "$action"
