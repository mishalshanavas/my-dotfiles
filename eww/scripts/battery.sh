#!/usr/bin/env bash
# Eww deflisten — battery via upower
# Output: "icon percentage%"

find_battery() {
    upower -e 2>/dev/null | awk '/battery/ {print; exit}'
}

critical_notified=false

render() {
    local info state_raw pct status icon

    info=$(upower -i "$BAT_DEV" 2>/dev/null | awk -F': *' '
        /^[[:space:]]*state:/      { state = $2 }
        /^[[:space:]]*percentage:/ { pct = $2; gsub(/%/, "", pct); gsub(/\.[0-9]*/, "", pct) }
        END { if (state == "") state = "unknown"; print state "|" pct }
    ')

    state_raw=${info%%|*}
    pct=${info#*|}

    case "$state_raw" in
        charging|fully-charged|pending-charge) status="charging" ;;
        *) status="discharging" ;;
    esac

    if [ "$status" = "charging" ]; then
        icon=$'\ue1a3'
    elif [ -n "$pct" ] && [ "$pct" -ge 90 ]; then icon=$'\ue1a5'
    elif [ -n "$pct" ] && [ "$pct" -ge 70 ]; then icon=$'\uf0a1'
    elif [ -n "$pct" ] && [ "$pct" -ge 50 ]; then icon=$'\uf09f'
    elif [ -n "$pct" ] && [ "$pct" -ge 20 ]; then icon=$'\uf09e'
    else icon=$'\uf09c'
    fi

    if [[ "$pct" =~ ^[0-9]+$ ]] && [ "$pct" -le 10 ] && [ "$status" = discharging ]; then
        if [ "$critical_notified" = false ]; then
            notify-send -u critical "Battery low" "${pct}% remaining. Connect the charger." 2>/dev/null || true
            critical_notified=true
        fi
    else
        critical_notified=false
    fi

    if [ -n "$pct" ]; then
        printf '%s %s%%\n' "$icon" "$pct"
    else
        printf '%s --%%\n' "$icon"
    fi
}

BAT_DEV=$(find_battery)
while [ -z "$BAT_DEV" ]; do
    printf '%s N/A\n' $'\uf09c'
    sleep 30
    BAT_DEV=$(find_battery)
done

render
if command -v upower >/dev/null 2>&1; then
    upower --monitor 2>/dev/null | while IFS= read -r line; do
        case "$line" in
            *"$BAT_DEV"*) render ;;
        esac
    done
fi

while sleep 30; do
    render
done
