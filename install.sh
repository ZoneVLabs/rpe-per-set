#!/usr/bin/env bash
# Build RPE per Set and copy it onto a Garmin watch over USB (MTP), into GARMIN/Apps. Sideloading only: this never
# talks to the Connect IQ Store. macOS and Linux; on Windows, copy bin/rpe-per-set.prg into GARMIN\Apps in Explorer.
#   ./install.sh                     # Forerunner 265
#   DEVICE=venu3 ./install.sh        # any product id in manifest.xml (KEY and SDK as for build.sh)
# Needs libmtp and pkg-config (macOS: brew install libmtp pkg-config; Debian/Ubuntu: apt install libmtp-dev
# mtp-tools pkg-config). Quit Garmin Express, and unmount the watch in your file manager: either holds the USB
# connection.
set -euo pipefail
cd "$(dirname "$0")"
PRG=bin/rpe-per-set.prg
NAME=RPEPERSET.PRG

if pgrep -f "Garmin Express" >/dev/null 2>&1; then
  echo "Garmin Express (or its Service) is running and holds the USB connection: quit it, then run this again." >&2
  exit 1
fi

./build.sh
mkdir -p tools/bin
# shellcheck disable=SC2046  # pkg-config prints several flags
cc -o tools/bin/mtp_send tools/mtp_send.c $(pkg-config --cflags --libs libmtp)

APPS=$(mtp-folders 2>/dev/null | awk -F'\t' '$2 == "  Apps" { print $1; exit }')
[ -n "$APPS" ] || { echo "GARMIN/Apps not found: is the watch plugged in?" >&2; exit 1; }
tools/bin/mtp_send "$PRG" "$NAME" "$APPS" 2>&1 | grep -v "association type" || true
mtp-files 2>/dev/null | grep -A3 "Filename: $NAME" | grep -E "Filename|File size" \
  || { echo "not found on the watch after sending" >&2; exit 1; }
echo "Done: unplug the watch; it installs the field on disconnect."
