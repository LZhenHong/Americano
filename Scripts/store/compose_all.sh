#!/usr/bin/env bash
# Compose 2560x1600 marketing screenshots from raw captures, per Scripts/store/captions.txt.
# Output: Store/screenshots/<locale>/01..04_*.png (numeric prefix = display order).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
CAPTIONS="$ROOT/Scripts/store/captions.txt"
COMPOSE="$ROOT/Scripts/store/compose"

if compgen -G "$ROOT/Build/store-capture/*.pending" >/dev/null; then
  echo "Incomplete capture. Re-run the failed capture before composing." >&2
  exit 1
fi
STAGE=$(mktemp -d)
trap 'rm -rf "$STAGE"' EXIT
[[ -x "$COMPOSE" && "$COMPOSE" -nt "$ROOT/Scripts/store/compose.swift" ]] || swiftc -O "$ROOT/Scripts/store/compose.swift" -o "$COMPOSE"

while IFS='|' read -r LOCALE SHOT HEADLINE SUBTITLE; do
  [[ -z "${LOCALE}" || "${LOCALE}" == \#* ]] && continue
  IN="$ROOT/Store/screenshots/raw/${LOCALE}/${SHOT}.png"
  [[ -s "$IN" ]] || { echo "Missing raw capture: $IN" >&2; exit 1; }
  OUTDIR="$STAGE/$LOCALE"
  mkdir -p "$OUTDIR"
  case "$SHOT" in
    onboarding) N=01 ;;
    general)    N=02 ;;
    durations)  N=03 ;;
    battery)    N=04 ;;
    *) echo "unknown shot: $SHOT" >&2; exit 1 ;;
  esac
  OUT="$OUTDIR/${N}_${SHOT}.png"
  "$COMPOSE" "$IN" "$HEADLINE" "$SUBTITLE" "$OUT"
  [[ -s "$OUT" ]] || { echo "Missing output: $OUT" >&2; exit 1; }
done < "$CAPTIONS"

cp -R "$STAGE/." "$ROOT/Store/screenshots/"
echo "composed into $ROOT/Store/screenshots/"
