#!/usr/bin/env bash
render() { niri msg --json workspaces 2>/dev/null | jq -c 'sort_by(.idx) | map({idx, is_focused})'; }
render
while true; do
 niri msg event-stream 2>/dev/null | while IFS= read -r line; do
  case "$line" in *Workspace*) render;; esac
 done
 sleep 1
done
