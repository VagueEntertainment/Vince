#!/usr/bin/env bash
# Two-player end-to-end test of Vince: a throwaway Thicket server (thicket_sdk/tests/server.sh), an owner that
# registers the app, and two copies of the app (amy and bob), each with its own user:// folder.
#   GODOT=/path/to/godot-4.6 THICKET_SERVICE=~/Dev/Thicket-Service tests/e2e.sh
# Optional: WORK (kept), PG_PORT (55490), PORT (63190), SVC_TREE=1 (the service's working tree), THICKET_SDK, VISUAL=1.
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/.." && pwd)
: "${GODOT:?Set GODOT to a Godot 4.6 binary}"
: "${THICKET_SERVICE:?Set THICKET_SERVICE to a Thicket-Service checkout}"
THICKET_SDK=${THICKET_SDK:-$ROOT/../thicket_sdk}
WORK=${WORK:-$(mktemp -d -t vince-e2e.XXXXXX)}
export PG_PORT=${PG_PORT:-55490} PORT=${PORT:-63190}
mkdir -p "$WORK" "$WORK/shared"
export XDG_DATA_HOME="$WORK/xdg-server"
. "$THICKET_SDK/tests/server.sh"
start_server
RDNS="com.vince.e2e$(date +%s)"
# VISUAL=1: amy and bob open windows side by side (1280x720 at x 0 and 1280), for watching or recording.
peer() {  # $1 role
	mkdir -p "$WORK/xdg-$1"
	local view=(--headless)
	if [ "${VISUAL:-}" = 1 ] && [ "$1" != setup ]; then
		view=(--resolution 1280x720 --position "$([ "$1" = a ] && echo 0 || echo 1280),0")
	fi
	XDG_DATA_HOME="$WORK/xdg-$1" timeout 400 "$GODOT" "${view[@]}" --path "$ROOT" res://tests/e2e_peer.tscn -- --keep-window --role="$1" \
		--dir="$WORK/shared" --host="$HOST" --port="$PORT" --fp="$FP" --rdns="$RDNS" > "$WORK/$1.log" 2>&1 &
	pids+=("$!")
}
peer setup
peer a
peer b
n=${#pids[@]}
for p in "${pids[@]:n-3}"; do wait "$p" || true; done  # the three peers; server.sh's own pids come first
fails=0
for r in setup a b; do
	grep -E '^(PASS|FAIL|SUMMARY)|SCRIPT ERROR' "$WORK/$r.log" || echo "FAIL  [$r] printed no results (see $WORK/$r.log)"
	grep -q "^SUMMARY e2e $r PASS" "$WORK/$r.log" || fails=$((fails + 1))
done
echo "logs in $WORK"
[ "$fails" = 0 ]
