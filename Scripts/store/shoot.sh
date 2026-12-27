#!/usr/bin/env bash
# Capture one locale from a Debug build. Requires Screen Recording and Accessibility.
# Usage: shoot.sh <locale> <durationsTabName> <batteryTabName>
set -euo pipefail

LOCALE="$1"; DUR_TAB="$2"; BAT_TAB="$3"
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
DBG="$ROOT/Build/Build/Products/Debug/Americano.app/Contents/MacOS/Americano"
OUTPUT="${CAPTURE_ROOT:-$ROOT/Store/screenshots/raw}/$LOCALE"
mkdir -p "$ROOT/Build/store-capture"
PENDING="$ROOT/Build/store-capture/$LOCALE.pending"
touch "$PENDING"
RAW=$(mktemp -d)
cleanup() {
  # Only the background child launched by this invocation can own this job.
  if [[ -n "${PID:-}" ]] && jobs -pr | grep -Fxq "$PID"; then
    kill -TERM "$PID" 2>/dev/null || true
    wait "$PID" 2>/dev/null || true
  fi
  rm -rf "$RAW"
}
trap cleanup EXIT

"$DBG" -AppleLanguages "($LOCALE)" -showSettings -NSRequiresAquaSystemAppearance YES \
  -io.lzhlovesjyq.appstate.hasseenonboarding 0 &
PID=$!
sleep 3
kill -0 "$PID"
echo "locale=$LOCALE pid=$PID"

osascript - "$PID" <<'APPLESCRIPT' 2>/dev/null || true
on run argv
  set targetPID to item 1 of argv as integer
  tell application "System Events"
    tell (first process whose unix id is targetPID)
      repeat with w in windows
        set position of w to {-1000, 800}
      end repeat
    end tell
  end tell
end run
APPLESCRIPT
sleep 1

swift "$ROOT/Scripts/store/list.swift" "$PID" | tee "$RAW/windows.txt"
ONB_ID=$(awk -F'\t' '$2 == "layer=8" && $3 ~ /440x528/ {id=$1; n++} END {if (n == 1) print id}' "$RAW/windows.txt")
SET_ID=$(awk -F'\t' '$2 == "layer=0" {id=$1; n++} END {if (n == 1) print id}' "$RAW/windows.txt")
[[ -n "$ONB_ID" && -n "$SET_ID" ]] || { echo "Expected exactly one onboarding and one settings window" >&2; exit 1; }

screencapture -o -l"$ONB_ID" "$RAW/onboarding.png"
screencapture -o -l"$SET_ID" "$RAW/general.png"

capture_tab() {
  local tab="$1" target="$2"
  osascript - "$PID" "$tab" <<'APPLESCRIPT'
on run argv
  set targetPID to item 1 of argv as integer
  set tabName to item 2 of argv
  tell application "System Events"
    tell (first process whose unix id is targetPID)
      repeat with w in windows
        if exists button tabName of toolbar 1 of w then
          click button tabName of toolbar 1 of w
          return
        end if
      end repeat
      error "Settings tab not found"
    end tell
  end tell
end run
APPLESCRIPT
  sleep 1
  screencapture -o -l"$SET_ID" "$RAW/$target.png"
}
capture_tab "$DUR_TAB" durations
capture_tab "$BAT_TAB" battery

for shot in onboarding general durations battery; do
  [[ -s "$RAW/$shot.png" ]] || { echo "Missing $LOCALE/$shot" >&2; exit 1; }
done
mkdir -p "$OUTPUT"
cp "$RAW"/* "$OUTPUT/"
rm -f "$PENDING"
echo "done $LOCALE"
