#!/usr/bin/env bash
# Build RPE per Set. Signs with your Connect IQ developer key (never committed: see .gitignore).
#   ./build.sh            # bin/rpe-per-set.prg for the Forerunner 265 (to sideload or run in the simulator)
#   ./build.sh store      # bin/rpe-per-set.iq: the package for the Connect IQ Store, every product in manifest.xml
#   DEVICE=venu3 KEY=/path/to/developer_key.der SDK=/path/to/connectiq-sdk ./build.sh
# The SDK is found from SDK, then monkeyc on PATH, then the SDK Manager's folder (macOS, Linux or Windows).
set -euo pipefail
cd "$(dirname "$0")"
KEY="${KEY:-developer_key.der}"
DEVICE="${DEVICE:-fr265}"

find_monkeyc() {
  if [ -n "${SDK:-}" ]; then echo "$SDK/bin/monkeyc"; return; fi
  if command -v monkeyc >/dev/null 2>&1; then command -v monkeyc; return; fi
  local dir
  for dir in "$HOME/Library/Application Support/Garmin/ConnectIQ/Sdks" "$HOME/.Garmin/ConnectIQ/Sdks" \
             "${APPDATA:-/nonexistent}/Garmin/ConnectIQ/Sdks"; do
    if [ -d "$dir" ]; then
      local sdk
      sdk="$(ls -d "$dir"/connectiq-sdk-* 2>/dev/null | sort | tail -1)"
      if [ -n "$sdk" ]; then echo "$sdk/bin/monkeyc"; return; fi
    fi
  done
}

MONKEYC="$(find_monkeyc)"
[ -n "$MONKEYC" ] && [ -e "$MONKEYC" ] || { echo "Connect IQ SDK not found: set SDK=/path/to/connectiq-sdk" >&2; exit 1; }
[ -f "$KEY" ] || { echo "No developer key at $KEY (set KEY=..., or see the README to make one)" >&2; exit 1; }
mkdir -p bin
if [ "${1:-}" = "store" ]; then
  "$MONKEYC" -e -r -f monkey.jungle -o bin/rpe-per-set.iq -y "$KEY" -w
  echo "Built bin/rpe-per-set.iq (not uploaded: upload it yourself at apps.garmin.com/developer)."
else
  "$MONKEYC" -d "$DEVICE" -f monkey.jungle -o bin/rpe-per-set.prg -y "$KEY" -w
fi
