#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
godot_bin=${GODOT_BIN:-godot}
if ! command -v "$godot_bin" >/dev/null 2>&1; then
    godot_bin=/Applications/Godot.app/Contents/MacOS/Godot
fi
run_dir=$(mktemp -d "${TMPDIR:-/tmp}/coconut-tests.XXXXXXXX")
trap 'rm -rf "$run_dir"' EXIT HUP INT TERM
"$godot_bin" --headless --path . --log-file "$run_dir/import.log" --import
"$godot_bin" --headless --path . --log-file "$run_dir/test.log" --fixed-fps 60 \
    --audio-driver Dummy ${GODOT_TEST_FLAGS:-} res://tests/smoke.tscn -- "--profile=$run_dir/passport.json" "$@"
