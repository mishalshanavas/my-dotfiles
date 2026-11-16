#!/usr/bin/env bash
choice=$(printf 'Mute / unmute\nVolume up\nVolume down\n' | fuzzel --dmenu --prompt='Audio > ')
case "$choice" in
 'Mute / unmute') action=mute;;
 'Volume up') action=up;;
 'Volume down') action=down;;
 *) exit 0;;
esac
exec "$HOME/.config/eww/scripts/volume-adjust.sh" "$action"
