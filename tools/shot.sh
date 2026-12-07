#!/usr/bin/env bash
# bash tools/shot.sh <name> [keys json]   -> sends keys (optional) then saves a screenshot as <name>.jpeg
cd "$(dirname "$0")/.."
SP="${DGCC_SHOTS:-studio/shots/play}"
mkdir -p "$SP"
if [ -n "$2" ]; then python tools/mcp_call.py roblox user_keyboard_input --json "{\"actions\": $2}" --dm Client 2>&1 | tail -1; fi
out=$(python tools/mcp_call.py roblox screen_capture --json '{"capture_id":"ScreenCapture_1"}' --save-images "$SP" 2>&1 | tail -1)
f="${out#\[image saved\] }"
mv "$f" "$SP/$1.jpeg" && echo "$SP/$1.jpeg"
