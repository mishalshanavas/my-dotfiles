#!/usr/bin/env bash
# Eww deflisten — MPRIS music via dbus
# Output: playback status and display title as JSON. An empty status hides the control.

publish() {
    jq -cn --arg status "$1" --arg title "$2" '{status: $status, title: $title}'
}

render() {
    local status artist title

    # Prefer the actively playing MPRIS client; fall back to the first player.
    local player candidate
    local -a players
    mapfile -t players < <(dbus-send --session --dest=org.freedesktop.DBus \
        --type=method_call --print-reply /org/freedesktop/DBus \
        org.freedesktop.DBus.ListNames 2>/dev/null \
        | grep -o 'org.mpris.MediaPlayer2\.[^"]*')

    player=${players[0]:-}
    for candidate in "${players[@]}"; do
        status=$(dbus-send --session --dest="$candidate" --type=method_call \
            --print-reply /org/mpris/MediaPlayer2 \
            org.freedesktop.DBus.Properties.Get \
            string:org.mpris.MediaPlayer2.Player string:PlaybackStatus 2>/dev/null \
            | grep -o 'Playing\|Paused\|Stopped' | head -1)
        if [ "$status" = "Playing" ]; then
            player=$candidate
            break
        fi
    done

    if [ -z "$player" ]; then
        publish "" ""
        return
    fi

    # Get playback status
    status=$(dbus-send --session --dest="$player" --type=method_call \
        --print-reply /org/mpris/MediaPlayer2 \
        org.freedesktop.DBus.Properties.Get \
        string:org.mpris.MediaPlayer2.Player string:PlaybackStatus 2>/dev/null \
        | grep -o 'Playing\|Paused\|Stopped' | head -1)

    if [ -z "$status" ]; then
        publish "" ""
        return
    fi

    # Get metadata
    local metadata
    metadata=$(dbus-send --session --dest="$player" --type=method_call \
        --print-reply /org/mpris/MediaPlayer2 \
        org.freedesktop.DBus.Properties.Get \
        string:org.mpris.MediaPlayer2.Player string:Metadata 2>/dev/null)

    title=$(echo "$metadata" | awk '/xesam:title/{getline; sub(/.*string "/,""); sub(/".*/,""); print; exit}')
    # Artist is an array — get first string value after xesam:artist
    artist=$(echo "$metadata" | awk '/xesam:artist/{found=1; next} found && /^[[:space:]]*]/{exit} found && /string "/{sub(/.*string "/,""); sub(/".*/,""); print; exit}')

    if [ -n "$title" ] && [ -n "$artist" ]; then
        title="$title — $artist"
    fi
    publish "$status" "$title"
}

render
# Watch DBus for MPRIS changes. If dbus-monitor is unavailable or exits, fall
# back to a light poll so the Eww listener keeps producing updates.
if command -v dbus-monitor >/dev/null 2>&1; then
    dbus-monitor --session \
        "type='signal',interface='org.freedesktop.DBus.Properties',member='PropertiesChanged',arg0='org.mpris.MediaPlayer2.Player'" \
        "type='signal',interface='org.freedesktop.DBus',member='NameOwnerChanged',arg0namespace='org.mpris.MediaPlayer2'" \
        2>/dev/null | while IFS= read -r line; do
        case "$line" in
            *"member=PropertiesChanged"*|*"member=NameOwnerChanged"*) render ;;
        esac
    done
fi

while sleep 5; do
    render
done
