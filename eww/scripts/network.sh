#!/usr/bin/env bash
# Eww deflisten — network status via NetworkManager.
# Keep nmcli's state names in English without losing the Unicode icons.
export LC_ALL=C.UTF-8

render() {
    local state iface label eth connecting radio wifi_icon ethernet_icon
    wifi_icon=$'\ue63e'
    ethernet_icon=$'\ue8be'

    if ! command -v nmcli >/dev/null 2>&1; then
        printf '%s N/A\n' "$wifi_icon"
        return
    fi

    state=$(nmcli -t -f DEVICE,TYPE,STATE dev status 2>/dev/null)

    iface=$(printf '%s\n' "$state" | awk -F: '$2=="wifi" && $3=="connected" {print $1; exit}')
    if [ -n "$iface" ]; then
        # Read the active access point SSID, not the connection profile name.
        label=$(nmcli -t --escape no -f IN-USE,SSID dev wifi list ifname "$iface" --rescan no 2>/dev/null | sed -n 's/^\*://p' | head -n 1)
        [ -z "$label" ] || [ "$label" = "--" ] && label="WiFi"
        printf '%s %s\n' "$wifi_icon" "$label"
        return
    fi

    eth=$(printf '%s\n' "$state" | awk -F: '$2=="ethernet" && $3=="connected" {print $1; exit}')
    if [ -n "$eth" ]; then
        label=$(nmcli --escape no -g GENERAL.CONNECTION dev show "$eth" 2>/dev/null | head -n 1)
        if [ -z "$label" ] || [ "$label" = "--" ]; then label="Wired"; fi
        printf '%s %s\n' "$ethernet_icon" "$label"
        return
    fi

    connecting=$(printf '%s\n' "$state" | awk -F: '$2=="wifi" && $3 ~ /(connecting|configuring|prepare|need-auth)/ {print 1; exit}')
    if [ -n "$connecting" ]; then
        printf '%s …\n' "$wifi_icon"
        return
    fi

    radio=$(nmcli -t -f WIFI general 2>/dev/null | head -n 1)
    if [ "$radio" = "disabled" ]; then
        printf '%s Off\n' "$wifi_icon"
    else
        printf '%s Down\n' "$wifi_icon"
    fi
}

last=""

publish() {
    local current
    current=$(render)
    if [ "$current" != "$last" ]; then
        printf '%s\n' "$current"
        last=$current
    fi
}

publish

# NetworkManager emits state changes, so there is no need to wake up and fork
# several status commands every few seconds. Coalesce short bursts of events.
if command -v nmcli >/dev/null 2>&1; then
    nmcli monitor 2>/dev/null | while IFS= read -r _event; do
        sleep 0.15
        while IFS= read -r -t 0.02 _event; do :; done
        publish
    done
fi

# If the monitor exits, retain a slow recovery path instead of terminating the
# listener in a tight restart loop.
while sleep 30; do
    publish
done
