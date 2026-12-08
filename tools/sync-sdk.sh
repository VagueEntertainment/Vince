#!/usr/bin/env bash
# Copies the Thicket SDK into addons/thicket_sdk (git-ignored), as Thicket-examples/tools/sync-sdk.sh does.
#   THICKET_SDK=~/Dev/thicket_sdk tools/sync-sdk.sh
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
THICKET_SDK=${THICKET_SDK:-$ROOT/../thicket_sdk}
[ -f "$THICKET_SDK/plugin.cfg" ] || { echo "No SDK at $THICKET_SDK (set THICKET_SDK)" >&2; exit 1; }
mkdir -p "$ROOT/addons"
rsync -a --delete --exclude .git --exclude tests "$THICKET_SDK/" "$ROOT/addons/thicket_sdk/"
echo "synced addons/thicket_sdk <- $(git -C "$THICKET_SDK" rev-parse --short HEAD 2>/dev/null || echo "$THICKET_SDK")"
