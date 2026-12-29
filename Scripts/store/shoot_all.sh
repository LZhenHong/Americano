#!/usr/bin/env bash
# Publish the raw captures only when all store locales are complete.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
mkdir -p "$ROOT/Build/store-capture"
PENDING="$ROOT/Build/store-capture/all.pending"
touch "$PENDING"
CAPTURE_ROOT=$(mktemp -d)
export CAPTURE_ROOT
trap 'rm -rf "$CAPTURE_ROOT"' EXIT

"$ROOT/Scripts/store/shoot.sh" en-US Durations Battery
"$ROOT/Scripts/store/shoot.sh" zh-Hans 时长 电池
"$ROOT/Scripts/store/shoot.sh" zh-Hant 時長 電池

mkdir -p "$ROOT/Store/screenshots/raw"
cp -R "$CAPTURE_ROOT/." "$ROOT/Store/screenshots/raw/"
rm -f "$PENDING"
echo "all locales captured"
