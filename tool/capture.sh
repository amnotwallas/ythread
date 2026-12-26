#!/bin/bash
# Captures prototype screens from a running emulator or simulator.
# usage: tool/capture.sh android|ios <device> <out-dir> <light|dark> <route>...
set -euo pipefail
platform=$1 device=$2 out=$3 theme=$4; shift 4
app=dev.wallas.ythread
adb="${ANDROID_HOME:-$HOME/Library/Android/sdk}/platform-tools/adb"
mkdir -p "$out"
if [ "$platform" = android ]; then
  "$adb" -s "$device" shell cmd uimode night "$([ "$theme" = dark ] && echo yes || echo no)" >/dev/null
else
  xcrun simctl ui "$device" appearance "$theme"
fi
for route in "$@"; do
  file="$out/${route//\//-}-$theme.png"
  if [ "$platform" = android ]; then
    "$adb" -s "$device" shell am force-stop $app
    "$adb" -s "$device" shell am start -W -n $app/.MainActivity --es route "/$route" >/dev/null
    sleep "${SETTLE:-3.5}"
    "$adb" -s "$device" exec-out screencap -p > "$file"
  else
    xcrun simctl launch --terminate-running-process "$device" $app "--route=/$route" >/dev/null
    sleep "${SETTLE:-3.5}"
    xcrun simctl io "$device" screenshot "$file" >/dev/null 2>&1
  fi
  echo "$file"
done
